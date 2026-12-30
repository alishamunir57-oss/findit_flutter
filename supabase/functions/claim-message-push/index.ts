const channelId = "findit_chat_alerts_v2";
const webhookHeader = "x-webhook-secret";
const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

type ServiceAccount = {
  client_email: string;
  private_key: string;
  project_id: string;
};

type QueryRow = Record<string, unknown>;

let cachedFcmToken: string | null = null;
let cachedFcmTokenExpiry = 0;
let cachedServiceAccountEmail: string | null = null;

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function matchesWebhookSecret(
  received: string | null,
  expected: string,
): boolean {
  if (
    !received || expected.length < 32 || received.length !== expected.length
  ) {
    return false;
  }

  let difference = 0;
  for (let index = 0; index < expected.length; index += 1) {
    difference |= received.charCodeAt(index) ^ expected.charCodeAt(index);
  }
  return difference === 0;
}

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function decodePrivateKey(pem: string): ArrayBuffer {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s/g, "");
  const decoded = Uint8Array.from(
    atob(base64),
    (character) => character.charCodeAt(0),
  );
  const buffer = new ArrayBuffer(decoded.length);
  new Uint8Array(buffer).set(decoded);
  return buffer;
}

async function getFcmAccessToken(account: ServiceAccount): Promise<string> {
  const cachedToken = cachedFcmToken;
  if (
    cachedToken &&
    cachedFcmTokenExpiry > Date.now() &&
    cachedServiceAccountEmail === account.client_email
  ) {
    return cachedToken;
  }

  const issuedAt = Math.floor(Date.now() / 1000);
  const jwtHeader = base64Url(
    new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })),
  );
  const jwtClaims = base64Url(
    new TextEncoder().encode(
      JSON.stringify({
        iss: account.client_email,
        scope: "https://www.googleapis.com/auth/firebase.messaging",
        aud: "https://oauth2.googleapis.com/token",
        iat: issuedAt,
        exp: issuedAt + 3600,
      }),
    ),
  );
  const unsignedJwt = `${jwtHeader}.${jwtClaims}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    decodePrivateKey(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsignedJwt),
  );
  const assertion = `${unsignedJwt}.${base64Url(new Uint8Array(signature))}`;
  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!tokenResponse.ok) {
    throw new Error(
      `Google OAuth token request failed with status ${tokenResponse.status}.`,
    );
  }

  const tokenResult = await tokenResponse.json();
  if (typeof tokenResult.access_token !== "string") {
    throw new Error("Google OAuth did not return an access token.");
  }

  const accessToken = tokenResult.access_token;
  cachedFcmToken = accessToken;
  cachedFcmTokenExpiry = Date.now() +
    Math.max(60, Number(tokenResult.expires_in) - 60) * 1000;
  cachedServiceAccountEmail = account.client_email;
  return accessToken;
}

function getRequiredSecret(name: string): string {
  const value = Deno.env.get(name);
  if (!value) {
    throw new Error(`Missing required Edge Function secret: ${name}.`);
  }
  return value;
}

function getServiceAccount(): ServiceAccount {
  const rawServiceAccount = getRequiredSecret("FCM_SERVICE_ACCOUNT_JSON");
  let account: ServiceAccount;
  try {
    account = JSON.parse(rawServiceAccount) as ServiceAccount;
  } catch (error) {
    throw new Error(`FCM_SERVICE_ACCOUNT_JSON is not valid JSON: ${error}`);
  }
  if (!account.client_email || !account.private_key || !account.project_id) {
    throw new Error(
      "FCM service account JSON must contain client_email, private_key, and project_id.",
    );
  }
  return account;
}

async function selectRows(
  table: string,
  filters: Record<string, string>,
): Promise<QueryRow[]> {
  const supabaseUrl = getRequiredSecret("SUPABASE_URL");
  const serviceRoleKey = getRequiredSecret("SUPABASE_SERVICE_ROLE_KEY");
  const url = new URL(`/rest/v1/${table}`, supabaseUrl);
  for (const [key, value] of Object.entries(filters)) {
    url.searchParams.set(key, value);
  }

  const response = await fetch(url, {
    headers: {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      Accept: "application/json",
    },
  });
  if (!response.ok) {
    throw new Error(`Supabase lookup failed with status ${response.status}.`);
  }
  return await response.json() as QueryRow[];
}

async function sendToFcm(
  token: string,
  account: ServiceAccount,
  accessToken: string,
  claimId: string,
  messageId: string,
  title: string,
  body: string,
): Promise<{ success: boolean; invalidToken: boolean; errorCode?: string }> {
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${
      encodeURIComponent(account.project_id)
    }/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data: {
            type: "claim_message",
            claim_id: claimId,
            claim_message_id: messageId,
          },
          android: {
            priority: "HIGH",
            notification: {
              channel_id: channelId,
              sound: "default",
            },
          },
        },
      }),
    },
  );

  if (response.ok) return { success: true, invalidToken: false };

  const result = await response.json().catch(() => ({}));
  const errorCode = result?.error?.details?.find(
    (detail: Record<string, unknown>) => typeof detail.errorCode === "string",
  )?.errorCode ?? result?.error?.status ?? "FCM_SEND_FAILED";
  return {
    success: false,
    invalidToken: errorCode === "UNREGISTERED",
    errorCode: String(errorCode),
  };
}

async function deleteInvalidTokens(tokens: string[]): Promise<void> {
  if (tokens.length === 0) return;

  const supabaseUrl = getRequiredSecret("SUPABASE_URL");
  const serviceRoleKey = getRequiredSecret("SUPABASE_SERVICE_ROLE_KEY");
  for (const token of tokens) {
    const url = new URL("/rest/v1/user_push_tokens", supabaseUrl);
    url.searchParams.set("token", `eq.${token}`);
    const response = await fetch(url, {
      method: "DELETE",
      headers: {
        apikey: serviceRoleKey,
        Authorization: `Bearer ${serviceRoleKey}`,
        Prefer: "return=minimal",
      },
    });
    if (!response.ok) {
      throw new Error(
        `Could not remove an invalid push token (status ${response.status}).`,
      );
    }
  }
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const expectedSecret = Deno.env.get("CLAIM_MESSAGE_WEBHOOK_SECRET") ?? "";
  if (
    !matchesWebhookSecret(request.headers.get(webhookHeader), expectedSecret)
  ) {
    return jsonResponse({ error: "Unauthorized." }, 401);
  }

  let event: Record<string, unknown>;
  try {
    event = await request.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON webhook payload." }, 400);
  }

  const message = event.record as Record<string, unknown> | undefined;
  if (
    event.type !== "INSERT" ||
    event.schema !== "public" ||
    event.table !== "claim_messages" ||
    !message ||
    typeof message.id !== "string" ||
    typeof message.claim_id !== "string" ||
    typeof message.sender_id !== "string" ||
    !uuidPattern.test(message.id) ||
    !uuidPattern.test(message.claim_id) ||
    !uuidPattern.test(message.sender_id)
  ) {
    return jsonResponse({ error: "Invalid claim message event." }, 400);
  }

  try {
    const storedMessages = await selectRows("claim_messages", {
      select: "id,claim_id,sender_id,body",
      id: `eq.${message.id}`,
      claim_id: `eq.${message.claim_id}`,
      sender_id: `eq.${message.sender_id}`,
      limit: "1",
    });
    if (storedMessages.length === 0) {
      return jsonResponse({ status: "Message event not found." });
    }
    const storedMessage = storedMessages[0];

    const claims = await selectRows("claims", {
      select: "id,item_id,claimant_id",
      id: `eq.${storedMessage.claim_id}`,
      status: "eq.approved",
      limit: "1",
    });
    if (claims.length === 0) {
      return jsonResponse({ status: "No approved claim." });
    }
    const claim = claims[0];

    const items = await selectRows("items", {
      select: "id,user_id,title",
      id: `eq.${claim.item_id}`,
      limit: "1",
    });
    if (items.length === 0) {
      return jsonResponse({ status: "Related item not found." });
    }
    const item = items[0];

    const senderId = String(storedMessage.sender_id);
    const claimantId = String(claim.claimant_id);
    const ownerId = String(item.user_id);
    if (senderId !== claimantId && senderId !== ownerId) {
      return jsonResponse({ status: "Message sender is not a participant." });
    }
    const recipientId = senderId === claimantId ? ownerId : claimantId;

    const [senders, tokenRows] = await Promise.all([
      selectRows("users", {
        select: "id,full_name",
        id: `eq.${senderId}`,
        limit: "1",
      }),
      selectRows("user_push_tokens", {
        select: "token",
        user_id: `eq.${recipientId}`,
      }),
    ]);
    const tokens = tokenRows
      .map((row) => row.token)
      .filter((token): token is string =>
        typeof token === "string" && token.length > 0
      );
    if (tokens.length === 0) {
      console.warn("No registered FCM token for chat recipient.");
      return jsonResponse({ status: "No registered recipient devices." });
    }

    const serviceAccount = getServiceAccount();
    const accessToken = await getFcmAccessToken(serviceAccount);
    const senderName = String(senders[0]?.full_name ?? "").trim() ||
      "A FindIT user";
    const itemTitle = String(item.title ?? "").trim() || "your claim";
    const preview = String(storedMessage.body ?? "")
      .replace(/\s+/g, " ")
      .trim()
      .slice(0, 120);
    const results = await Promise.all(
      tokens.map((token) =>
        sendToFcm(
          token,
          serviceAccount,
          accessToken,
          String(claim.id),
          String(storedMessage.id),
          `${senderName} sent a message`,
          `${itemTitle}: ${preview}`,
        )
      ),
    );

    const invalidTokens = results
      .map((result, index) => result.invalidToken ? tokens[index] : null)
      .filter((token): token is string => token !== null);
    await deleteInvalidTokens(invalidTokens);

    const successCount = results.filter((result) => result.success).length;
    const failureCodes = [
      ...new Set(
        results
          .map((result) => result.errorCode)
          .filter((code): code is string => code !== undefined),
      ),
    ];
    if (failureCodes.length > 0) {
      console.warn("Some chat push deliveries failed.", {
        successCount,
        failureCount: results.length - successCount,
        failureCodes,
      });
    } else {
      console.info("Chat push delivery succeeded.", { successCount });
    }

    return jsonResponse({
      status: "Notification delivery processed.",
      successCount,
      failureCount: results.length - successCount,
    });
  } catch (error) {
    console.error("Claim message push delivery failed.", error);
    return jsonResponse({ error: "Notification delivery failed." }, 500);
  }
});

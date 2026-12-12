const crypto = require('crypto');

const packageName = process.env.GOOGLE_PLAY_PACKAGE_NAME || 'com.broshtech.examprep';
let cachedAccessToken = null;
let cachedAccessTokenExpiresAt = 0;

function serviceAccount() {
  const raw = process.env.GOOGLE_PLAY_SERVICE_ACCOUNT_JSON;
  if (!raw) throw new Error('Google Play verification is not configured on the server.');
  return JSON.parse(raw);
}

function base64Url(value) {
  return Buffer.from(value).toString('base64url');
}

async function getAccessToken() {
  if (cachedAccessToken && Date.now() < cachedAccessTokenExpiresAt - 60_000) return cachedAccessToken;
  const account = serviceAccount();
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))}.${base64Url(JSON.stringify({
    iss: account.client_email,
    scope: 'https://www.googleapis.com/auth/androidpublisher',
    aud: account.token_uri || 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }))}`;
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(unsigned);
  const assertion = `${unsigned}.${signer.sign(account.private_key, 'base64url')}`;
  const response = await fetch(account.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
  });
  const data = await response.json();
  if (!response.ok || !data.access_token) throw new Error('Google OAuth token request failed.');
  cachedAccessToken = data.access_token;
  cachedAccessTokenExpiresAt = Date.now() + Number(data.expires_in || 3600) * 1000;
  return cachedAccessToken;
}

async function getPlayPurchase(path) {
  const token = await getAccessToken();
  const response = await fetch(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(packageName)}/${path}`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  const data = await response.json();
  if (!response.ok) {
    const error = new Error(`Google Play purchase lookup failed (${response.status}).`);
    error.status = response.status;
    throw error;
  }
  return data;
}

async function verifyPurchase({ productId, purchaseToken, purchaseType }) {
  if (purchaseType === 'one_time') {
    const result = await getPlayPurchase(`purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`);
    return { active: Number(result.purchaseState) === 0, expiresAt: null };
  }
  const result = await getPlayPurchase(`purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`);
  const lineItem = (result.lineItems || []).find((item) => item.productId === productId);
  const expiresAt = lineItem?.expiryTime ? new Date(lineItem.expiryTime) : null;
  const allowedState = ['SUBSCRIPTION_STATE_ACTIVE', 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'];
  return {
    active: Boolean(lineItem && allowedState.includes(result.subscriptionState) && expiresAt && expiresAt > new Date()),
    expiresAt,
  };
}

module.exports = { verifyPurchase };

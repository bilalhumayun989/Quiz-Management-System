const crypto = require('crypto');
const express = require('express');
const auth = require('../middleware/auth');
const { pool } = require('../config/db');

const router = express.Router();
const TOKEN_REWARD = 25;
const TEST_REWARDED_UNITS = new Set([
  'ca-app-pub-3940256099942544/5224354917',
  'ca-app-pub-3940256099942544/1712485313',
]);
const SSV_KEYS_URL = 'https://gstatic.com/admob/reward/verifier-keys.json';
let cachedSsvKeys;
let cachedSsvKeysAt = 0;

async function loadSsvKeys() {
  if (cachedSsvKeys && Date.now() - cachedSsvKeysAt < 23 * 60 * 60 * 1000) {
    return cachedSsvKeys;
  }

  const response = await fetch(SSV_KEYS_URL, {
    signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) {
    const error = new Error(`AdMob key server returned ${response.status}`);
    error.retryable = true;
    throw error;
  }
  const body = await response.json();
  const keys = new Map(
    (body.keys || []).map((key) => [String(key.keyId), key.pem]),
  );
  if (!keys.size) throw new Error('AdMob did not return verification keys.');
  cachedSsvKeys = keys;
  cachedSsvKeysAt = Date.now();
  return keys;
}

async function verifySsvRequest(req) {
  const rawQuery = req.originalUrl.split('?')[1] || '';
  const signatureMarker = rawQuery.lastIndexOf('&signature=');
  const keyIdMarker = rawQuery.lastIndexOf('&key_id=');
  if (signatureMarker < 0 || keyIdMarker <= signatureMarker) {
    throw new Error('The AdMob callback signature is missing.');
  }

  const signatureText = req.query.signature;
  const keyId = String(req.query.key_id || '');
  if (typeof signatureText !== 'string' || !/^\d+$/.test(keyId)) {
    throw new Error('The AdMob callback signature is malformed.');
  }

  let keys;
  try {
    keys = await loadSsvKeys();
  } catch (error) {
    error.retryable = true;
    throw error;
  }
  const publicKey = keys.get(keyId);
  if (!publicKey) throw new Error('AdMob callback used an unknown signing key.');

  const signature = Buffer.from(
    signatureText.replace(/-/g, '+').replace(/_/g, '/'),
    'base64',
  );
  const signedData = Buffer.from(rawQuery.slice(0, signatureMarker), 'utf8');
  try {
    if (!crypto.verify('sha256', signedData, publicKey, signature)) {
      throw new Error('AdMob callback signature verification failed.');
    }
  } catch (error) {
    if (error.message === 'AdMob callback signature verification failed.') throw error;
    throw new Error('AdMob callback signature verification failed.');
  }
}

async function grantReward(transactionId, userId, adUnit) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows: inserted } = await client.query(
      `INSERT INTO ad_reward_transactions (transaction_id, user_id, amount, ad_unit)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (transaction_id) DO NOTHING
       RETURNING transaction_id`,
      [transactionId, userId, TOKEN_REWARD, adUnit],
    );

    if (inserted.length) {
      const { rows: updatedUsers } = await client.query(
        'UPDATE users SET token_balance = token_balance + $1 WHERE id = $2 RETURNING token_balance',
        [TOKEN_REWARD, userId],
      );
      if (!updatedUsers.length) throw new Error('Reward account was not found.');
      await client.query('COMMIT');
      return { tokenBalance: Number(updatedUsers[0].token_balance), duplicate: false };
    }

    const { rows: users } = await client.query(
      'SELECT token_balance FROM users WHERE id = $1',
      [userId],
    );
    if (!users.length) throw new Error('Reward account was not found.');
    await client.query('COMMIT');
    return { tokenBalance: Number(users[0].token_balance), duplicate: true };
  } catch (error) {
    error.retryable = true;
    await client.query('ROLLBACK').catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

// Development only: Google's sample rewarded unit calls this after the SDK's
// earned-reward callback. Never enable this endpoint in a production server.
router.post('/test-reward', auth, async (req, res) => {
  if (
    process.env.NODE_ENV === 'production' ||
    process.env.ADMOB_ALLOW_TEST_REWARDS !== 'true'
  ) {
    return res.status(404).json({ message: 'Test ad rewards are disabled.' });
  }

  const { transactionId, adUnitId } = req.body;
  if (
    typeof transactionId !== 'string' ||
    transactionId.length < 8 ||
    transactionId.length > 100 ||
      !/^test-[a-zA-Z0-9-]+$/.test(transactionId) ||
    !TEST_REWARDED_UNITS.has(adUnitId)
  ) {
    return res.status(400).json({ message: 'Invalid test ad reward.' });
  }

  try {
    const reward = await grantReward(transactionId, req.user.id, adUnitId);
    return res.json({ ...reward, rewardedTokens: TOKEN_REWARD });
  } catch (error) {
    console.error('Test ad reward failed:', error.message);
    return res.status(500).json({ message: 'Could not add the test ad reward.' });
  }
});

// Configure this URL as the rewarded ad unit's AdMob SSV callback before using
// real ad units. The signature and unique transaction ID prevent forged or
// repeated token grants.
router.get('/admob-ssv', async (req, res) => {
  try {
    await verifySsvRequest(req);
    const userId = String(req.query.user_id || '');
    const transactionId = String(req.query.transaction_id || '');
    const rewardAmount = String(req.query.reward_amount || '');
    const rewardItem = String(req.query.reward_item || '');
    const adUnit = String(req.query.ad_unit || '');
    const configuredUnit = process.env.ADMOB_REWARDED_AD_UNIT_ID ||
      'ca-app-pub-3940256099942544/5224354917';
    const expectedUnit = configuredUnit.split('/').pop();

    if (
      !/^\d+$/.test(userId) ||
      !transactionId ||
      transactionId.length > 255 ||
      rewardAmount !== String(TOKEN_REWARD) ||
      rewardItem.toLowerCase() !== 'tokens' ||
      (adUnit !== expectedUnit && adUnit !== configuredUnit)
    ) {
      return res.status(400).send('Invalid rewarded ad callback.');
    }

    await grantReward(transactionId, userId, adUnit);
    return res.status(200).send('OK');
  } catch (error) {
    console.error('AdMob SSV verification failed:', error.message);
    // Invalid callbacks should not be retried. Network, key-service, and DB
    // failures need a 5xx so AdMob can retry the signed callback.
    const retryable = error.retryable === true;
    return res.status(retryable ? 500 : 400)
      .send(retryable ? 'Temporary reward processing failure.' : 'Invalid AdMob callback.');
  }
});

module.exports = router;

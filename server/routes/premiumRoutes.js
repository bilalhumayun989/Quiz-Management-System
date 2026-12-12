const express = require('express');
const auth = require('../middleware/auth');
const { pool } = require('../config/db');
const { verifyPurchase } = require('../services/googlePlayBilling');

const router = express.Router();
const products = new Map([
  ['premium_lifetime', 'one_time'],
  ['premium_monthly', 'subscription'],
  ['premium_yearly', 'subscription'],
]);

async function updateEntitlement(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT COALESCE(BOOL_OR(active AND purchase_type = 'one_time'), FALSE) AS lifetime,
            MAX(expires_at) FILTER (WHERE active AND purchase_type = 'subscription') AS expires_at,
            COALESCE((SELECT is_premium FROM users WHERE id = $1), FALSE) AS admin_premium
       FROM play_purchases WHERE user_id = $1`, [userId]);
  const entitlement = rows[0];
  await client.query('UPDATE users SET premium_lifetime = $2, premium_expires_at = $3 WHERE id = $1', [userId, entitlement.lifetime, entitlement.expires_at]);
  return {
    isPremium: Boolean(entitlement.admin_premium || entitlement.lifetime || (entitlement.expires_at && new Date(entitlement.expires_at) > new Date())),
    premiumExpiresAt: entitlement.expires_at,
  };
}

router.post('/verify', auth, async (req, res) => {
  const productId = String(req.body.productId || '');
  const purchaseToken = String(req.body.purchaseToken || '');
  const purchaseType = products.get(productId);
  if (!purchaseType || !purchaseToken || purchaseToken.length > 4096) return res.status(400).json({ message: 'Invalid purchase details.' });
  try {
    const verified = await verifyPurchase({ productId, purchaseToken, purchaseType });
    if (!verified.active) return res.status(400).json({ message: 'Google Play has not confirmed an active purchase.' });
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const ownership = await client.query('SELECT user_id, product_id FROM play_purchases WHERE purchase_token = $1 FOR UPDATE', [purchaseToken]);
      if (ownership.rows[0] && String(ownership.rows[0].user_id) !== String(req.user.id)) {
        await client.query('ROLLBACK');
        return res.status(409).json({ message: 'This purchase is already linked to another account.' });
      }
      if (ownership.rows[0] && ownership.rows[0].product_id !== productId) {
        await client.query('ROLLBACK');
        return res.status(409).json({ message: 'This purchase token is linked to a different product.' });
      }
      await client.query(
        `INSERT INTO play_purchases (purchase_token, user_id, product_id, purchase_type, active, expires_at, updated_at)
         VALUES ($1, $2, $3, $4, TRUE, $5, NOW())
         ON CONFLICT (purchase_token) DO UPDATE SET active = TRUE, expires_at = EXCLUDED.expires_at, updated_at = NOW()`,
        [purchaseToken, req.user.id, productId, purchaseType, verified.expiresAt],
      );
      const premium = await updateEntitlement(req.user.id, client);
      await client.query('COMMIT');
      return res.json(premium);
    } catch (error) {
      await client.query('ROLLBACK').catch(() => {});
      throw error;
    } finally { client.release(); }
  } catch (error) {
    console.error('Play purchase verification failed:', error.message);
    return res.status(503).json({ message: 'Could not verify your purchase with Google Play. Please retry.' });
  }
});

router.get('/status', auth, async (req, res) => {
  try {
    const { rows } = await pool.query('SELECT * FROM play_purchases WHERE user_id = $1', [req.user.id]);
    for (const purchase of rows) {
      try {
        const verified = await verifyPurchase({ productId: purchase.product_id, purchaseToken: purchase.purchase_token, purchaseType: purchase.purchase_type });
        await pool.query('UPDATE play_purchases SET active = $2, expires_at = $3, updated_at = NOW() WHERE purchase_token = $1', [purchase.purchase_token, verified.active, verified.expiresAt]);
      } catch (error) {
        console.error('Stored Play purchase refresh failed:', error.message);
      }
    }
    const premium = await updateEntitlement(req.user.id);
    return res.json(premium);
  } catch (error) {
    console.error('Premium status refresh failed:', error.message);
    return res.status(500).json({ message: 'Could not refresh premium status.' });
  }
});

module.exports = router;

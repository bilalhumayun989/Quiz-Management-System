const fs = require('fs/promises');
const path = require('path');
const { pool } = require('../config/db');

const uploadDirectory = path.join(__dirname, '..', 'uploads');

async function deleteExpiredAccounts() {
  const client = await pool.connect();
  try {
    while (true) {
      await client.query('BEGIN');
      try {
        const { rows } = await client.query(
          `SELECT id, email, image FROM users
           WHERE deletion_requested_at <= NOW() - INTERVAL '14 days'
           ORDER BY deletion_requested_at
           LIMIT 1 FOR UPDATE SKIP LOCKED`,
        );
        const user = rows[0];
        if (!user) {
          await client.query('COMMIT');
          break;
        }
        await client.query('DELETE FROM password_reset_codes WHERE email = $1', [user.email]);
        await client.query('DELETE FROM users WHERE id = $1', [user.id]);
        await client.query('COMMIT');
        if (user.image) {
          const imageName = path.basename(user.image);
          await fs.unlink(path.join(uploadDirectory, imageName)).catch((error) => {
            if (error.code !== 'ENOENT') throw error;
          });
        }
        console.log(`Permanently deleted account ${user.id} after recovery period.`);
      } catch (error) {
        await client.query('ROLLBACK').catch(() => {});
        console.error('Could not delete an expired account:', error.message);
        break;
      }
    }
  } finally {
    client.release();
  }
}

module.exports = { deleteExpiredAccounts };

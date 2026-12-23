import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  authenticateUser,
  verifyTokenFromHeader,
  requireAuth,
  requireRole,
} from './auth.js';

test('authenticates valid technician and returns verifiable JWT', () => {
  const { token, user } = authenticateUser('tech@clinic-innsbruck.at', 'password123');
  assert.equal(user.role, 'TECHNICIAN');
  assert.equal(user.tenantId, 'clinic-innsbruck');

  const decoded = verifyTokenFromHeader(`Bearer ${token}`);
  assert.ok(decoded);
  assert.equal(decoded.email, user.email);
});

test('rejects invalid credentials with UNAUTHENTICATED', () => {
  assert.throws(
    () => authenticateUser('tech@clinic-innsbruck.at', 'wrong-password'),
    (err: any) => err?.extensions?.code === 'UNAUTHENTICATED'
  );
});

test('requireAuth blocks unauthenticated access', () => {
  assert.throws(
    () => requireAuth(null),
    (err: any) => err?.extensions?.code === 'UNAUTHENTICATED'
  );
});

test('requireRole blocks VIEWER from hardware control with FORBIDDEN', () => {
  const { user } = authenticateUser('viewer@clinic-innsbruck.at', 'password123');
  assert.throws(
    () => requireRole(user, ['TECHNICIAN', 'ADMIN']),
    (err: any) => err?.extensions?.code === 'FORBIDDEN'
  );
});

test('requireRole allows TECHNICIAN and ADMIN', () => {
  const { user } = authenticateUser('admin@clinic-innsbruck.at', 'password123');
  const checked = requireRole(user, ['TECHNICIAN', 'ADMIN']);
  assert.equal(checked.role, 'ADMIN');
});

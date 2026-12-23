import jwt from 'jsonwebtoken';
import { GraphQLError } from 'graphql';

export type Role = 'VIEWER' | 'TECHNICIAN' | 'ADMIN';

export interface AuthUser {
  id: string;
  email: string;
  name: string;
  role: Role;
  tenantId: string;
}

interface StoredUser extends AuthUser {
  password: string; // Demo only; production would use bcrypt/argon2 password hashes
}

const JWT_SECRET = process.env.JWT_SECRET || 'device-pulse-local-dev-secret';

const DEMO_USERS: StoredUser[] = [
  {
    id: 'u-1',
    email: 'admin@clinic-innsbruck.at',
    password: 'password123',
    name: 'Dr. Anna Gruber (Admin)',
    role: 'ADMIN',
    tenantId: 'clinic-innsbruck',
  },
  {
    id: 'u-2',
    email: 'tech@clinic-innsbruck.at',
    password: 'password123',
    name: 'Lukas Hofer (Technician)',
    role: 'TECHNICIAN',
    tenantId: 'clinic-innsbruck',
  },
  {
    id: 'u-3',
    email: 'viewer@clinic-innsbruck.at',
    password: 'password123',
    name: 'Sara Moser (Viewer)',
    role: 'VIEWER',
    tenantId: 'clinic-innsbruck',
  },
  {
    id: 'u-4',
    email: 'admin@clinic-vienna.at',
    password: 'password123',
    name: 'Markus Weber (Vienna Clinic)',
    role: 'ADMIN',
    tenantId: 'clinic-vienna',
  },
];

export function authenticateUser(email: string, password: string): { token: string; user: AuthUser } {
  const found = DEMO_USERS.find(
    (u) => u.email.toLowerCase() === email.toLowerCase() && u.password === password
  );

  if (!found) {
    throw new GraphQLError('Invalid email or password', {
      extensions: { code: 'UNAUTHENTICATED' },
    });
  }

  const user: AuthUser = {
    id: found.id,
    email: found.email,
    name: found.name,
    role: found.role,
    tenantId: found.tenantId,
  };

  const token = jwt.sign(user, JWT_SECRET, { expiresIn: '12h' });
  return { token, user };
}

export function verifyTokenFromHeader(authHeader?: string): AuthUser | null {
  if (!authHeader || !authHeader.startsWith('Bearer ')) return null;
  const token = authHeader.slice('Bearer '.length).trim();
  try {
    return jwt.verify(token, JWT_SECRET) as AuthUser;
  } catch {
    return null;
  }
}

export function requireAuth(user: AuthUser | null): AuthUser {
  if (!user) {
    throw new GraphQLError('Authentication required. Please log in first.', {
      extensions: { code: 'UNAUTHENTICATED' },
    });
  }
  return user;
}

export function requireRole(user: AuthUser | null, allowedRoles: Role[]): AuthUser {
  const authed = requireAuth(user);
  if (!allowedRoles.includes(authed.role)) {
    throw new GraphQLError(
      `Forbidden: role "${authed.role}" cannot perform this action. Required: ${allowedRoles.join(' or ')}.`,
      { extensions: { code: 'FORBIDDEN' } }
    );
  }
  return authed;
}

import { ApolloServer } from '@apollo/server';
import { startStandaloneServer } from '@apollo/server/standalone';
import { GraphQLError } from 'graphql';
import { typeDefs } from './schema.js';
import {
  authenticateUser,
  verifyTokenFromHeader,
  requireAuth,
  requireRole,
  type AuthUser,
} from './auth.js';
import {
  startMqttBridge,
  getDevicesForTenant,
  getDeviceById,
  sendLedCommand,
  type DeviceRecord,
  type LedColor,
} from './mqttBridge.js';

interface GraphQLContext {
  user: AuthUser | null;
}

const resolvers = {
  Device: {
    telemetryHistory: (parent: DeviceRecord, args: { limit?: number }) => {
      const limit = Math.max(1, Math.min(args.limit ?? 15, 30));
      return parent.telemetryHistory.slice(0, limit);
    },
    recentEvents: (parent: DeviceRecord, args: { limit?: number }) => {
      const limit = Math.max(1, Math.min(args.limit ?? 10, 20));
      return parent.recentEvents.slice(0, limit);
    },
  },

  Query: {
    me: (_: unknown, __: unknown, ctx: GraphQLContext) => ctx.user,

    devices: (_: unknown, __: unknown, ctx: GraphQLContext) => {
      const user = requireAuth(ctx.user);
      // Multi-tenancy: users ONLY receive devices belonging to their own clinic/tenant
      return getDevicesForTenant(user.tenantId);
    },

    device: (_: unknown, args: { id: string }, ctx: GraphQLContext) => {
      const user = requireAuth(ctx.user);
      const device = getDeviceById(args.id);
      if (!device || device.tenantId !== user.tenantId) {
        throw new GraphQLError('Device not found in your organization', {
          extensions: { code: 'NOT_FOUND' },
        });
      }
      return device;
    },
  },

  Mutation: {
    login: (_: unknown, args: { email: string; password: string }) => {
      return authenticateUser(args.email, args.password);
    },

    setDeviceLed: (
      _: unknown,
      args: { deviceId: string; color: LedColor },
      ctx: GraphQLContext
    ) => {
      // RBAC: Only TECHNICIAN or ADMIN can send commands to physical hardware
      const user = requireRole(ctx.user, ['TECHNICIAN', 'ADMIN']);
      const device = getDeviceById(args.deviceId);
      if (!device || device.tenantId !== user.tenantId) {
        throw new GraphQLError('Device not found in your organization', {
          extensions: { code: 'NOT_FOUND' },
        });
      }
      return sendLedCommand(args.deviceId, args.color);
    },

    acknowledgeAlert: (
      _: unknown,
      args: { deviceId: string },
      ctx: GraphQLContext
    ) => {
      const user = requireRole(ctx.user, ['TECHNICIAN', 'ADMIN']);
      const device = getDeviceById(args.deviceId);
      if (!device || device.tenantId !== user.tenantId) {
        throw new GraphQLError('Device not found in your organization', {
          extensions: { code: 'NOT_FOUND' },
        });
      }
      return sendLedCommand(args.deviceId, 'GREEN');
    },
  },
};

// 1. Start MQTT bridge listening to your ESP32-C6
startMqttBridge(process.env.MQTT_URL || 'mqtt://localhost:1883');

// 2. Start GraphQL Server
const server = new ApolloServer<GraphQLContext>({
  typeDefs,
  resolvers,
});

const { url } = await startStandaloneServer(server, {
  listen: { port: 4000 },
  context: async ({ req }) => ({
    user: verifyTokenFromHeader(req.headers.authorization),
  }),
});

console.log(`🚀 GraphQL API ready at ${url}`);

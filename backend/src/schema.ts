export const typeDefs = `#graphql
  enum Role {
    VIEWER
    TECHNICIAN
    ADMIN
  }

  enum DeviceStatus {
    ONLINE
    OFFLINE
  }

  enum LedColor {
    GREEN
    BLUE
    RED
    OFF
  }

  type User {
    id: ID!
    email: String!
    name: String!
    role: Role!
    tenantId: String!
  }

  type AuthPayload {
    token: String!
    user: User!
  }

  type TelemetryPoint {
    temperatureC: Float!
    uptimeSec: Int!
    rssi: Int!
    ledState: LedColor!
    alertActive: Boolean!
    timestamp: String!
  }

  type DeviceEvent {
    event: String!
    uptimeSec: Int!
    timestamp: String!
  }

  type Device {
    id: ID!
    name: String!
    tenantId: String!
    status: DeviceStatus!
    ledState: LedColor!
    alertActive: Boolean!
    latestTelemetry: TelemetryPoint
    telemetryHistory(limit: Int = 15): [TelemetryPoint!]!
    recentEvents(limit: Int = 10): [DeviceEvent!]!
    lastSeen: String
  }

  type Query {
    me: User
    devices: [Device!]!
    device(id: ID!): Device
  }

  type Mutation {
    login(email: String!, password: String!): AuthPayload!
    setDeviceLed(deviceId: ID!, color: LedColor!): Device!
    acknowledgeAlert(deviceId: ID!): Device!
  }
`;

import mqtt from 'mqtt';

export type DeviceStatus = 'ONLINE' | 'OFFLINE';
export type LedColor = 'GREEN' | 'BLUE' | 'RED' | 'OFF';

export interface TelemetryPoint {
  temperatureC: number;
  uptimeSec: number;
  rssi: number;
  ledState: LedColor;
  alertActive: boolean;
  timestamp: string;
}

export interface DeviceEvent {
  event: string;
  uptimeSec: number;
  timestamp: string;
}

export interface DeviceRecord {
  id: string;
  name: string;
  tenantId: string;
  status: DeviceStatus;
  ledState: LedColor;
  alertActive: boolean;
  latestTelemetry: TelemetryPoint | null;
  telemetryHistory: TelemetryPoint[];
  recentEvents: DeviceEvent[];
  lastSeen: string | null;
}

// In-memory store (pre-registered to tenant "clinic-innsbruck")
const devices = new Map<string, DeviceRecord>([
  [
    'esp32-c6-01',
    {
      id: 'esp32-c6-01',
      name: 'Sterilizer Sensor Node #1 (Innsbruck)',
      tenantId: 'clinic-innsbruck',
      status: 'OFFLINE',
      ledState: 'OFF',
      alertActive: false,
      latestTelemetry: null,
      telemetryHistory: [],
      recentEvents: [],
      lastSeen: null,
    },
  ],
]);

let mqttClient: mqtt.MqttClient | null = null;

export function startMqttBridge(brokerUrl = 'mqtt://localhost:1883') {
  mqttClient = mqtt.connect(brokerUrl);

  mqttClient.on('connect', () => {
    console.log(`[MQTT Bridge] Connected to ${brokerUrl}`);
    mqttClient?.subscribe('devices/#', (err) => {
      if (err) console.error('[MQTT Bridge] Subscribe error:', err);
      else console.log('[MQTT Bridge] Subscribed to devices/#');
    });
  });

  mqttClient.on('message', (topic, messageBuffer) => {
    const parts = topic.split('/'); // e.g., ["devices", "esp32-c6-01", "telemetry"]
    if (parts.length !== 3 || parts[0] !== 'devices') return;

    const [, deviceId, channel] = parts;
    const raw = messageBuffer.toString();
    const now = new Date().toISOString();

    let device = devices.get(deviceId);
    if (!device) {
      device = {
        id: deviceId,
        name: `IoT Node (${deviceId})`,
        tenantId: 'clinic-innsbruck',
        status: 'ONLINE',
        ledState: 'OFF',
        alertActive: false,
        latestTelemetry: null,
        telemetryHistory: [],
        recentEvents: [],
        lastSeen: now,
      };
      devices.set(deviceId, device);
    }

    if (channel === 'status') {
      device.status = raw.trim().toLowerCase() === 'online' ? 'ONLINE' : 'OFFLINE';
      device.lastSeen = now;
      console.log(`[MQTT Bridge] ${deviceId} status -> ${device.status}`);
      return;
    }

    if (channel === 'telemetry') {
      try {
        const data = JSON.parse(raw);
        const point: TelemetryPoint = {
          temperatureC: Number(data.temperatureC ?? 0),
          uptimeSec: Number(data.uptimeSec ?? 0),
          rssi: Number(data.rssi ?? 0),
          ledState: (data.ledState ?? 'OFF') as LedColor,
          alertActive: Boolean(data.alertActive),
          timestamp: now,
        };
        device.status = 'ONLINE';
        device.ledState = point.ledState;
        device.alertActive = point.alertActive;
        device.latestTelemetry = point;
        device.lastSeen = now;
        device.telemetryHistory.unshift(point);
        if (device.telemetryHistory.length > 30) device.telemetryHistory.pop();
      } catch (e) {
        console.error('[MQTT Bridge] Invalid telemetry JSON:', raw);
      }
      return;
    }

    if (channel === 'events') {
      try {
        const data = JSON.parse(raw);
        const ev: DeviceEvent = {
          event: String(data.event ?? 'UNKNOWN'),
          uptimeSec: Number(data.uptimeSec ?? 0),
          timestamp: now,
        };
        device.recentEvents.unshift(ev);
        if (device.recentEvents.length > 20) device.recentEvents.pop();
        console.log(`[MQTT Bridge] Event from ${deviceId}: ${ev.event}`);
      } catch (e) {
        console.error('[MQTT Bridge] Invalid event JSON:', raw);
      }
    }
  });
}

export function getDevicesForTenant(tenantId: string): DeviceRecord[] {
  return Array.from(devices.values()).filter((d) => d.tenantId === tenantId);
}

export function getDeviceById(deviceId: string): DeviceRecord | undefined {
  return devices.get(deviceId);
}

export function sendLedCommand(deviceId: string, color: LedColor): DeviceRecord {
  const device = devices.get(deviceId);
  if (!device) {
    throw new Error(`Device ${deviceId} not found`);
  }
  if (!mqttClient || !mqttClient.connected) {
    throw new Error('MQTT broker is not connected');
  }

  const topic = `devices/${deviceId}/command`;
  const payload = JSON.stringify({ led: color });
  mqttClient.publish(topic, payload);

  // Optimistically update local state (hardware will echo telemetry within milliseconds)
  device.ledState = color;
  if (color !== 'RED') device.alertActive = false;

  console.log(`[MQTT Bridge] Sent command to ${topic} -> ${payload}`);
  return device;
}

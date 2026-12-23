// DevicePulse ESP32-C6 MQTT Node
// Publishes JSON telemetry + LWT status + button alerts; subscribes to LED commands

#include <WiFi.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>
#include "secrets.h"

const int   MQTT_PORT  = 1883;
const char* DEVICE_ID  = "esp32-c6-01";
const int   BUTTON_PIN = 9; // Physical BOOT button (Active LOW)

const char* TOPIC_STATUS    = "devices/esp32-c6-01/status";
const char* TOPIC_TELEMETRY = "devices/esp32-c6-01/telemetry";
const char* TOPIC_COMMAND   = "devices/esp32-c6-01/command";
const char* TOPIC_EVENTS    = "devices/esp32-c6-01/events";

WiFiClient wifiClient;
PubSubClient mqttClient(wifiClient);

String currentLedState = "GREEN";
bool alertActive = false;
unsigned long lastTelemetryMs = 0;
unsigned long lastButtonMs = 0;

void applyLedState(const String& state) {
  currentLedState = state;
  if (state == "RED") {
    rgbLedWrite(RGB_BUILTIN, 40, 0, 0);
  } else if (state == "GREEN") {
    rgbLedWrite(RGB_BUILTIN, 0, 30, 0);
  } else if (state == "BLUE") {
    rgbLedWrite(RGB_BUILTIN, 0, 0, 30);
  } else {
    currentLedState = "OFF";
    rgbLedWrite(RGB_BUILTIN, 0, 0, 0);
  }
}

void publishTelemetry() {
  JsonDocument doc;
  doc["deviceId"]     = DEVICE_ID;
  doc["temperatureC"] = round(temperatureRead() * 100.0) / 100.0;
  doc["uptimeSec"]    = millis() / 1000;
  doc["rssi"]         = WiFi.RSSI();
  doc["ledState"]     = currentLedState;
  doc["alertActive"]  = alertActive;

  char payload[256];
  serializeJson(doc, payload, sizeof(payload));

  mqttClient.publish(TOPIC_TELEMETRY, payload);
  Serial.printf("[PUB] %s -> %s\n", TOPIC_TELEMETRY, payload);
}

void onMqttMessage(char* topic, byte* payload, unsigned int length) {
  Serial.printf("[SUB] Message on %s\n", topic);

  JsonDocument doc;
  DeserializationError err = deserializeJson(doc, payload, length);
  if (err) {
    Serial.printf("[ERR] Invalid JSON command: %s\n", err.c_str());
    return;
  }

  if (doc["led"].is<const char*>()) {
    String requestedLed = doc["led"].as<String>();
    requestedLed.toUpperCase();
    applyLedState(requestedLed);
    if (requestedLed != "RED") {
      alertActive = false;
    }
    Serial.printf("[CMD] LED updated to %s\n", currentLedState.c_str());
    publishTelemetry();
  }
}

void connectWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  Serial.printf("[WIFI] Connecting to %s", WIFI_SSID);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);

  while (WiFi.status() != WL_CONNECTED) {
    delay(400);
    Serial.print(".");
  }
  Serial.printf("\n[WIFI] Connected! Device IP: %s\n", WiFi.localIP().toString().c_str());
}

void connectMqtt() {
  while (!mqttClient.connected()) {
    Serial.printf("[MQTT] Connecting to %s:%d...\n", MQTT_BROKER_IP, MQTT_PORT);

    bool connected = mqttClient.connect(
      DEVICE_ID,
      TOPIC_STATUS,
      1,
      true,
      "offline"
    );

    if (connected) {
      Serial.println("[MQTT] Connected!");
      mqttClient.publish(TOPIC_STATUS, "online", true);
      mqttClient.subscribe(TOPIC_COMMAND);
      applyLedState("GREEN");
      publishTelemetry();
    } else {
      Serial.printf("[MQTT] Failed (rc=%d). Retrying in 3s...\n", mqttClient.state());
      delay(3000);
    }
  }
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  pinMode(BUTTON_PIN, INPUT_PULLUP);

  connectWiFi();

  mqttClient.setServer(MQTT_BROKER_IP, MQTT_PORT);
  mqttClient.setBufferSize(512);
  mqttClient.setCallback(onMqttMessage);
}

void loop() {
  connectWiFi();
  if (!mqttClient.connected()) {
    connectMqtt();
  }
  mqttClient.loop();

  if (digitalRead(BUTTON_PIN) == LOW && (millis() - lastButtonMs > 800)) {
    lastButtonMs = millis();
    alertActive = !alertActive;
    applyLedState(alertActive ? "RED" : "GREEN");

    JsonDocument ev;
    ev["deviceId"]  = DEVICE_ID;
    ev["event"]     = alertActive ? "MAINTENANCE_ALERT" : "ALERT_CLEARED";
    ev["uptimeSec"] = millis() / 1000;

    char buf[192];
    serializeJson(ev, buf, sizeof(buf));
    mqttClient.publish(TOPIC_EVENTS, buf);
    Serial.printf("[EVENT] %s\n", buf);
    publishTelemetry();
  }

  if (millis() - lastTelemetryMs >= 3000) {
    lastTelemetryMs = millis();
    publishTelemetry();
  }
}

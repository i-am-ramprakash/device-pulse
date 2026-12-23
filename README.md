# DevicePulse — End-to-End IoT Monitoring Platform

Full-stack IoT device monitoring prototype built with **ESP32-C6**, **MQTT (Eclipse Mosquitto)**, **GraphQL (Apollo Server + TypeScript)**, and **Flutter (Web & Mobile)**.

## Architecture

    [ESP32-C6 DevKitC-1] ──(Wi-Fi / MQTT + LWT)──► [Mosquitto Broker]
                                                            │
                                                            ▼
                                      [GraphQL API (Apollo Server + TypeScript)]
                                        • Schema-first Queries & Mutations
                                        • JWT Authentication & RBAC
                                        • Multi-tenant Clinic Isolation
                                                            │
                                                            ▼
                                           [Flutter App (Web & Mobile)]
                                        • Live Telemetry & Sparkline Chart
                                        • Physical BOOT Alert & Acknowledge
                                        • Role-Aware Remote LED Control

## Features Demonstrated
- **Hardware & Firmware (`firmware/`):** ESP32-C6 DevKitC-1 reads onboard chip temperature & Wi-Fi RSSI, detects physical `BOOT` button alerts, controls its RGB LED via remote JSON commands, and publishes MQTT **Last Will & Testament (LWT)** offline status.
- **GraphQL Backend (`backend/`):** Strongly typed GraphQL schema (`Query`, `Mutation`, enums) bridging MQTT ↔ API, protected with **JWT auth**, **RBAC** (`VIEWER` blocked from hardware mutations with `FORBIDDEN`), and **multi-tenancy** (`clinic-innsbruck` vs. `clinic-vienna`).
- **Flutter Frontend (`app/`):** Responsive Material 3 dashboard using `graphql_flutter`, typed Dart models, 2s live telemetry polling, custom `CustomPainter` sparkline chart, alert acknowledgement, and remote LED control.
- **Testing & CI/CD (`.github/workflows/ci.yml`):** Automated unit tests for auth/RBAC + GitHub Actions CI running backend tests and Flutter web build verification.

## Quick Start
1. Start MQTT broker: `mosquitto -c infra/mosquitto.conf -v` (or `docker compose -f infra/docker-compose.yml up -d`)
2. Flash `firmware/device_pulse_node/` to an ESP32-C6 DevKitC-1 (copy `secrets.h.example` to `secrets.h`)
3. Start GraphQL API: `cd backend && npm install && npm run dev`
4. Run Flutter Web app: `cd app && flutter pub get && flutter run -d chrome`

## Demo Accounts (Local Dev)
Password for all demo accounts: `password123`
- `admin@clinic-innsbruck.at` (`ADMIN`, full access to Innsbruck hardware)
- `tech@clinic-innsbruck.at` (`TECHNICIAN`, full access to Innsbruck hardware)
- `viewer@clinic-innsbruck.at` (`VIEWER`, read-only — mutations return `FORBIDDEN`)
- `admin@clinic-vienna.at` (`ADMIN`, separate tenant — cannot see Innsbruck hardware)

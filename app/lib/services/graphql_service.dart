import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/device_models.dart';

class GraphQLService {
  final String endpoint;
  String? _token;
  late GraphQLClient _client;

  GraphQLService({this.endpoint = 'http://localhost:4000/'}) {
    _rebuildClient();
  }

  void _rebuildClient() {
    final httpLink = HttpLink(endpoint);
    final authLink = AuthLink(
      getToken: () async => _token != null ? 'Bearer $_token' : null,
    );
    _client = GraphQLClient(
      link: authLink.concat(httpLink),
      cache: GraphQLCache(),
    );
  }

  void logout() {
    _token = null;
    _rebuildClient();
  }

  static const String _loginMutation = r'''
    mutation Login($email: String!, $password: String!) {
      login(email: $email, password: $password) {
        token
        user {
          id
          email
          name
          role
          tenantId
        }
      }
    }
  ''';

  static const String _devicesQuery = r'''
    query GetDevices {
      devices {
        id
        name
        tenantId
        status
        ledState
        alertActive
        lastSeen
        latestTelemetry {
          temperatureC
          uptimeSec
          rssi
          ledState
          alertActive
          timestamp
        }
        telemetryHistory(limit: 15) {
          temperatureC
          uptimeSec
          rssi
          ledState
          alertActive
          timestamp
        }
        recentEvents(limit: 8) {
          event
          uptimeSec
          timestamp
        }
      }
    }
  ''';

  static const String _setLedMutation = r'''
    mutation SetDeviceLed($deviceId: ID!, $color: LedColor!) {
      setDeviceLed(deviceId: $deviceId, color: $color) {
        id
        ledState
        alertActive
        status
      }
    }
  ''';

  static const String _ackAlertMutation = r'''
    mutation AcknowledgeAlert($deviceId: ID!) {
      acknowledgeAlert(deviceId: $deviceId) {
        id
        ledState
        alertActive
        status
      }
    }
  ''';

  String _extractError(OperationException? exception) {
    if (exception == null) return 'Unknown GraphQL error';
    if (exception.graphqlErrors.isNotEmpty) {
      return exception.graphqlErrors.first.message;
    }
    return exception.linkException?.toString() ?? 'Network error connecting to $endpoint';
  }

  Future<UserModel> login(String email, String password) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_loginMutation),
        variables: {'email': email, 'password': password},
      ),
    );
    if (result.hasException) {
      throw Exception(_extractError(result.exception));
    }
    final payload = result.data!['login'] as Map<String, dynamic>;
    _token = payload['token'] as String;
    _rebuildClient();
    return UserModel.fromJson(payload['user'] as Map<String, dynamic>);
  }

  Future<List<DeviceModel>> fetchDevices() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(_devicesQuery),
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );
    if (result.hasException) {
      throw Exception(_extractError(result.exception));
    }
    final list = result.data?['devices'] as List<dynamic>? ?? [];
    return list
        .map((item) => DeviceModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> setDeviceLed(String deviceId, String color) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_setLedMutation),
        variables: {'deviceId': deviceId, 'color': color},
      ),
    );
    if (result.hasException) {
      throw Exception(_extractError(result.exception));
    }
  }

  Future<void> acknowledgeAlert(String deviceId) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(_ackAlertMutation),
        variables: {'deviceId': deviceId},
      ),
    );
    if (result.hasException) {
      throw Exception(_extractError(result.exception));
    }
  }
}

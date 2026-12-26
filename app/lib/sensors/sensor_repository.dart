import 'sensor_reading.dart';

abstract interface class SensorRepository {
  Future<List<SensorReading>> fetchSensors();
}

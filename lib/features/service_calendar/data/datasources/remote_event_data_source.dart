import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../models/event_model.dart';

abstract class RemoteEventDataSource {
  Future<List<EventModel>> fetchUpcomingEvents();
}

class RemoteEventDataSourceImpl implements RemoteEventDataSource {
  final Dio dio;

  RemoteEventDataSourceImpl(this.dio);

  @override
  Future<List<EventModel>> fetchUpcomingEvents() async {
    try {
      final response = await dio.get('/events/upcoming');

      if (response.statusCode == 200) {
        final list = response.data as List<dynamic>;
        return list.map((json) => EventModel.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw const ServerFailure('Failed to fetch upcoming events.');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const NetworkFailure('No internet connection. Unable to sync calendar.');
      }
      throw ServerFailure(e.message ?? 'Server error occurred while syncing events.');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}

final remoteEventDataSourceProvider = Provider<RemoteEventDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return RemoteEventDataSourceImpl(dio);
});

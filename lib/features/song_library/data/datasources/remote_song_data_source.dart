import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../models/song_model.dart';

abstract class RemoteSongDataSource {
  Future<List<SongModel>> searchOnlineSongs(String query);
}

class RemoteSongDataSourceImpl implements RemoteSongDataSource {
  final Dio dio;

  RemoteSongDataSourceImpl(this.dio);

  @override
  Future<List<SongModel>> searchOnlineSongs(String query) async {
    try {
      final response = await dio.get(
        '/songs/search',
        queryParameters: {'q': query},
      );

      if (response.statusCode == 200) {
        final list = response.data as List<dynamic>;
        return list.map((json) => SongModel.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw const ServerFailure('Failed to fetch online songs.');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const NetworkFailure('No internet connection. Unable to search online.');
      }
      throw ServerFailure(e.message ?? 'Server error occurred while searching songs.');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}

final remoteSongDataSourceProvider = Provider<RemoteSongDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return RemoteSongDataSourceImpl(dio);
});

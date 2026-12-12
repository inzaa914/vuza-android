import 'dart:io';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';

class YoutubeService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['https://www.googleapis.com/auth/youtube.upload'],
  );

  Future<String?> signInAndGetToken() async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    return auth.accessToken;
  }

  Future<String> uploadVideo({
    required String videoPath,
    required String title,
    required String description,
    required List<String> tags,
  }) async {
    final token = await signInAndGetToken();
    if (token == null) {
      throw Exception('Google Sign-In cancelled or failed.');
    }

    final dio = Dio();
    final file = File(videoPath);
    final fileSize = await file.length();

    final initRes = await dio.post(
      'https://www.googleapis.com/upload/youtube/v3/videos?uploadType=resumable&part=snippet,status',
      options: Options(headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Length': fileSize.toString(),
        'X-Upload-Content-Type': 'video/mp4',
      }),
      data: {
        'snippet': {
          'title': title,
          'description': description,
          'tags': tags,
          'categoryId': '22',
        },
        'status': {'privacyStatus': 'private'},
      },
    );

    final uploadUrl = initRes.headers.value('location');
    if (uploadUrl == null) {
      throw Exception('Failed to initialize YouTube upload session.');
    }

    final bytes = await file.readAsBytes();
    final uploadRes = await dio.put(
      uploadUrl,
      options: Options(headers: {
        'Content-Type': 'video/mp4',
        'Content-Length': fileSize.toString(),
      }),
      data: Stream.fromIterable([bytes]),
    );

    return uploadRes.data['id'].toString();
  }
}

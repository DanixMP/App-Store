import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

void configureAdapter(Dio client) {
  client.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
  client.options.headers['X-ClassDrop-Client'] = 'web';
}

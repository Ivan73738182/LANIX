/// Общие константы приложения.
const String kAppName = 'LANIX';

/// Порт локального сервера. Участники подключаются к ws://<адрес организатора>:<порт>/ws
const int kLanPort = 8765;

/// Организатор подключается к своему серверу по петле (он тоже участник группы).
const String kLoopbackHost = '127.0.0.1';

const int kMaxNameLength = 30;
const int kMaxTextLength = 2000;
const int kMinPasswordLength = 6;
const int kMaxPasswordLength = 64;

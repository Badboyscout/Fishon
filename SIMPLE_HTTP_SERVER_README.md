# Simple HTTP Server для Android/iOS

Простой HTTP сервер на чистом `dart:io HttpServer` без внешних зависимостей.

## Особенности

- ✅ Работает на Android и iOS
- ✅ Использует только `dart:io HttpServer`
- ✅ Нет зависимости от shelf или других библиотек
- ✅ Легковесный и быстрый
- ✅ Полная поддержка CORS

## API Endpoints

### POST /join
Присоединение участника к соревнованию.

**Request:**
```json
{
  "participantId": "participant_1",
  "name": "Иван",
  "surname": "Иванов",
  "participantNumber": "123",
  "pin": "1234"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Успешно присоединились к соревнованию",
  "data": {
    "id": "participant_1",
    "name": "Иван",
    "surname": "Иванов",
    "participantNumber": "123",
    "joinedAt": "2024-01-20T10:30:00.000Z"
  }
}
```

### POST /catch
Отправка улова участника.

**Request:**
```json
{
  "participantId": "participant_1",
  "fishTypeName": "Окунь",
  "quantity": 5,
  "pointsPerPiece": 5,
  "notes": "Пойман на воблер"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Улов успешно зарегистрирован",
  "data": {
    "id": "1234567890",
    "participantId": "participant_1",
    "fishTypeName": "Окунь",
    "quantity": 5,
    "pointsPerPiece": 5,
    "totalPoints": 25,
    "caughtAt": "2024-01-20T10:35:00.000Z",
    "notes": "Пойман на воблер"
  }
}
```

### GET /results
Получение текущих результатов соревнования.

**Response:**
```json
{
  "competitionId": "competition_1",
  "competitionName": "Рыбалка на озере",
  "participants": [...],
  "catches": [...],
  "leaderboard": [
    {
      "participantId": "participant_1",
      "participantName": "Иван Иванов",
      "totalPoints": 50,
      "totalCatches": 10
    }
  ],
  "isActive": true
}
```

### GET /status
Проверка статуса сервера.

**Response:**
```json
{
  "status": "running",
  "competitionId": "competition_1",
  "competitionName": "Рыбалка на озере",
  "participantsCount": 5,
  "catchesCount": 25
}
```

## Использование

```dart
// Создание сервера
final server = SimpleHttpServer(
  port: 8080,
  competitionId: 'competition_1',
  competitionName: 'Рыбалка на озере',
  pin: '1234', // Опционально
);

// Запуск сервера
await server.start();

// Добавление видов рыб
server.addFishType('Окунь', 5);
server.addFishType('Щука', 10);

// Остановка сервера
await server.stop();

// Получение состояния
final state = server.getState();
```

## Android Permissions

В `AndroidManifest.xml` должны быть разрешения:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

## Обработка ошибок

Сервер обрабатывает все ошибки и возвращает соответствующие HTTP статус коды:
- `200` - Успешно
- `400` - Неверный запрос
- `403` - Неверный PIN-код
- `404` - Endpoint не найден
- `500` - Внутренняя ошибка сервера

## CORS Support

Сервер автоматически добавляет CORS заголовки для всех запросов, позволяя клиентам из браузера или мобильных приложений подключаться без проблем.

## Безопасность

- Опциональный PIN-код для защиты от несанкционированного доступа
- Проверка существования участника перед принятием улова
- Защита от дубликатов участников

## Технические детали

- Использует `HttpServer.bind(InternetAddress.anyIPv4, port)`
- Обрабатывает запросы асинхронно через `listen()`
- Все данные хранятся в памяти (Map и List)
- Автоматическое вычисление таблицы лидеров
- Поддержка JSON сериализации/десериализации

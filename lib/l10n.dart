import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Язык интерфейса. Выбирается в «Настройки → Язык» и сохраняется на телефоне.
class LocaleStore extends ChangeNotifier {
  LocaleStore._();
  static final LocaleStore instance = LocaleStore._();

  Locale _locale = const Locale('ru');
  Locale get locale => _locale;
  bool get isEnglish => _locale.languageCode == 'en';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString('language');
      if (code != null && (code == 'ru' || code == 'en')) _locale = Locale(code);
    } catch (_) {}
  }

  Future<void> setLanguage(String code) async {
    if (code != 'ru' && code != 'en') return;
    if (code == _locale.languageCode) return;
    _locale = Locale(code);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', code);
    } catch (_) {}
    notifyListeners();
    // Как и при смене палитры, перерисовываем всё дерево, чтобы надписи
    // в уже открытых экранах поменялись сразу.
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
  }

  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}

/// Перевод пользовательских надписей. Русский текст служит ключом, поэтому
/// данные записей (названия, описания, места) остаются как есть.
String tr(String value) => LocaleStore.instance.isEnglish ? (_en[value] ?? value) : value;

/// Перевод строки с подстановками: trf('Выйти из {name}', {'name': 'аккаунта'}).
String trf(String value, Map<String, Object?> args) {
  var result = tr(value);
  args.forEach((key, arg) => result = result.replaceAll('{$key}', '$arg'));
  return result;
}

const Map<String, String> _en = {
  // Заголовок и общие надписи
  'Дневник путешественника': 'Travel Diary',
  'Не указано': 'Not specified',
  'Не указан': 'Not specified',
  'Место не выбрано': 'No place selected',
  'Дата не выбрана': 'No date selected',
  'Тип не указан': 'No type specified',
  'Жильё не указано': 'No lodging specified',
  'Транспорт не указан': 'No transport specified',
  'Все': 'All',
  'Отмена': 'Cancel',
  'Готово': 'Done',
  'Сохранить': 'Save',
  'Сбросить': 'Reset',
  'Ошибка': 'Error',
  'Ошибка: {error}': 'Error: {error}',
  'нет данных': 'no data',
  'нет связи': 'no connection',

  // Типы, транспорт, жильё, пол, палитры (значения данных остаются русскими)
  'Отдых': 'Leisure',
  'Работа': 'Work',
  'Учёба': 'Study',
  'Семья и друзья': 'Family & friends',
  'Другое': 'Other',
  'Самолёт': 'Plane',
  'Поезд': 'Train',
  'Автомобиль': 'Car',
  'Автобус': 'Bus',
  'Паром': 'Ferry',
  'Отель': 'Hotel',
  'Апартаменты': 'Apartments',
  'Хостел': 'Hostel',
  'Дом друзей': "Friends' house",
  'Кемпинг': 'Camping',
  'Женский': 'Female',
  'Мужской': 'Male',
  'Весна': 'Spring',
  'Лаванда': 'Lavender',
  'Море': 'Sea',
  'Персик': 'Peach',
  'Графит': 'Graphite',

  // Вход и регистрация
  'Регистрация': 'Sign up',
  'Вход': 'Sign in',
  'Войти': 'Sign in',
  'Войти в аккаунт': 'Sign in to your account',
  'Создать аккаунт': 'Create account',
  'Уже есть аккаунт? Войти': 'Already have an account? Sign in',
  'Нет аккаунта? Зарегистрироваться': 'No account? Sign up',
  'Забыли пароль?': 'Forgot password?',
  'Продолжить без аккаунта': 'Continue without an account',
  'Пароль': 'Password',
  'Повторите пароль': 'Repeat password',
  'Войдите, чтобы ваши записи сохранялись на сервере и были доступны на всех устройствах.':
      'Sign in to keep your entries saved on the server and available on all your devices.',
  'Проверьте адрес электронной почты': 'Check your email address',
  'Пароль должен быть не короче 6 символов': 'Password must be at least 6 characters',
  'Пароли не совпадают': 'Passwords do not match',
  'Введите свою почту выше, и мы пришлём письмо для сброса пароля':
      'Enter your email above and we will send a password reset link',
  'Письмо для сброса пароля отправлено на {email}':
      'Password reset email sent to {email}',
  'Не удалось подключиться. Проверьте интернет и попробуйте ещё раз.':
      'Could not connect. Check your internet connection and try again.',
  'Неверная почта или пароль': 'Wrong email or password',
  'Эта почта уже зарегистрирована. Попробуйте войти':
      'This email is already registered. Try signing in',
  'Слишком простой пароль. Нужно не меньше 6 символов':
      'Password is too weak. Use at least 6 characters',
  'Этот аккаунт отключён': 'This account is disabled',
  'Слишком много попыток. Подождите немного и повторите':
      'Too many attempts. Wait a little and try again',
  'Нет соединения с интернетом': 'No internet connection',
  'Вход по почте и паролю не включён в Firebase':
      'Email and password sign-in is not enabled in Firebase',
  'Что-то пошло не так': 'Something went wrong',
  'Что-то пошло не так ({code})': 'Something went wrong ({code})',

  // Списки поездок и планов
  'Мои поездки': 'My trips',
  'Мои планы': 'My plans',
  'Поездки': 'Trips',
  'Планы': 'Plans',
  'Поиск': 'Search',
  'Тип': 'Type',
  'Сортировка': 'Sort',
  'Показывать': 'Show',
  'Избранное': 'Favorites',
  'Архив': 'Archive',
  'Сначала новые': 'Newest first',
  'Сначала старые': 'Oldest first',
  'По названию': 'By name',
  'Применить': 'Apply',

  // Форма записи
  'Новая поездка': 'New trip',
  'Новый план': 'New plan',
  'Редактировать поездку': 'Edit trip',
  'Редактировать план': 'Edit plan',
  'Название': 'Title',
  'Напишите название': 'Enter a title',
  'Напишите название поездки': 'Enter the trip title',
  'Напишите название плана': 'Enter the plan title',
  'Страна, город': 'Country, city',
  'Добавьте место': 'Add a place',
  'Добавьте место на карте': 'Select a place on the map',
  'Дата': 'Date',
  'Выберите дату': 'Select a date',
  'Выберите дату (необязательно)': 'Select a date (optional)',
  'Выберите дату поездки': 'Select the trip date',
  'Выберите даты': 'Select dates',
  'Сбросить дату': 'Clear date',
  'Описание': 'Description',
  'Напишите ваши впечатления': 'Write your impressions',
  'Добавьте свои цели и желания': 'Add your goals and wishes',
  'Дополнительно': 'More details',
  'Тип поездки': 'Trip type',
  'Транспорт': 'Transport',
  'Место проживания': 'Lodging',
  'Расходы': 'Expenses',
  'Бюджет': 'Budget',
  'Количество человек': 'People',
  'Фотографии': 'Photos',
  'Фотографии ({count}/{max})': 'Photos ({count}/{max})',
  'Обложка': 'Cover',
  'Нажмите на фото, чтобы сделать его обложкой': 'Tap a photo to make it the cover',
  'Добавьте от 1 до {max}': 'Add from 1 to {max}',
  'Добавлено {count} из {max}': 'Added {count} of {max}',
  'Можно добавить не больше {max} фотографий': 'You can add no more than {max} photos',
  'Не удалось получить доступ к галерее': 'Could not access the gallery',
  'Не удалось открыть камеру': 'Could not open the camera',
  'Готовим ссылку…': 'Preparing the link…',
  'Войдите в аккаунт, чтобы получить ссылку. Отправлен текст записи.':
      'Sign in to get a link. The entry text was sent instead.',
  'Не удалось создать ссылку. Отправлен текст записи.':
      'Could not create a link. The entry text was sent instead.',
  'Добавить фото': 'Add a photo',
  'Сделать фото': 'Take a photo',
  'Выбрать из галереи': 'Choose from gallery',
  'Добавьте хотя бы одну фотографию': 'Add at least one photo',

  // Карта
  'Выбор места': 'Select a place',
  'Выбрать': 'Select',
  'Найти город или место': 'Find a city or place',
  'Нажмите на карту, чтобы поставить точку': 'Tap the map to set a point',
  'Ничего не найдено. Проверьте интернет или запрос.':
      'Nothing found. Check your internet connection or search query.',

  // Настройки
  'Настройки': 'Settings',
  'Имя': 'First name',
  'Фамилия': 'Last name',
  'Пол': 'Gender',
  'Дом': 'Home',
  'Выберите': 'Select',
  'Выберите на карте': 'Select on the map',
  'Оформление': 'Appearance',
  'Уведомления': 'Notifications',
  'Язык': 'Language',
  'Синхронизировать': 'Sync',
  'Синхронизация…': 'Syncing…',
  'Все записи сохранены на сервере': 'All entries saved to the server',
  'Выйти из аккаунта': 'Sign out',
  'Выйти из аккаунта?': 'Sign out?',
  'Выйти': 'Sign out',
  'Сохраняем записи на сервер…': 'Saving entries to the server…',
  'Не удалось сохранить записи на сервер: ': 'Could not save entries to the server: ',
  'Попробуйте позже.': 'Please try again later.',

  // Уведомления
  'Напоминания о поездках': 'Trip reminders',
  'Время напоминания': 'Reminder time',
  'Пробное уведомление': 'Test notification',
  'Не получилось: {error}': 'Could not do it: {error}',
  'Напоминание придёт за день до начала плана поездки в выбранное время.':
      'The reminder will arrive one day before the trip plan starts at the selected time.',
  'Напоминание за день до начала плана поездки':
      'A reminder one day before the trip plan starts',
  'уведомления не запустились': 'notifications failed to start',
  'уведомления не запустились: {error}': 'notifications failed to start: {error}',
  'Android не разрешил уведомления для приложения':
      'Android has not allowed notifications for the app',
  'Так будут выглядеть напоминания о поездках': 'This is how trip reminders will look',
  'ошибка': 'error',
  'ошибка: {error}': 'error: {error}',
  'Скоро поездка!': 'Trip coming soon!',
  '«{title}» начинается завтра': '"{title}" starts tomorrow',

  // Карточка записи и меню действий
  'Загружаем\nваши записи…': 'Loading\nyour entries…',
  'Нет добавленных\nзаписей': 'No entries\nyet',
  'Загружаем ваши записи…': 'Loading your entries…',
  'Редактировать': 'Edit',
  'Поделиться': 'Share',
  'Экспорт в PDF': 'Export to PDF',
  'В избранное': 'Add to favorites',
  'Убрать из избранного': 'Remove from favorites',
  'Добавлено в избранное': 'Added to favorites',
  'Убрано из избранного': 'Removed from favorites',
  'В архив': 'Move to archive',
  'Вернуть из архива': 'Restore from archive',
  'Перемещено в архив (Фильтр → Архив)': 'Moved to archive (Filter → Archive)',
  'Возвращено из архива': 'Restored from archive',
  'Удалить': 'Delete',
  'Удалить запись?': 'Delete entry?',
  '«{title}» будет удалена без возможности восстановления.':
      '"{title}" will be deleted permanently.',
  'Запись удалена': 'Entry deleted',
  'Не удалось поделиться записью': 'Could not share the entry',
  'Не удалось создать PDF': 'Could not create PDF',

  // PDF и синхронизация
  'Место': 'Place',
  'не выбрано': 'not selected',
  'Даты': 'Dates',
  'Жильё': 'Lodging',
  'План поездки': 'Trip plan',
  'Поездка': 'Trip',
  'нет доступа к базе (проверьте правила Firestore)':
      'no access to the database (check Firestore rules)',
  'нет связи с сервером': 'no connection to the server',
  'не выполнен вход': 'not signed in',
  'загрузка фото: код {code}': 'photo upload: code {code}',
  'функция фото: код {code} {text}': 'photo function: code {code} {text}',
};

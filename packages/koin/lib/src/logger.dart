/*
 * Copyright 2017-2020 the original author or authors.
 *
 * Licensed under the Apache License, Version 2.0 (the 'License');
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an 'AS IS' BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 * */

const koinTage = '[Koin]';

/// Log levels, from the most verbose to the least.
///
/// A logger set to a level logs messages of that level and of every level
/// after it: [info] logs info and error messages, [none] logs nothing.
enum Level { debug, info, error, none }

/// Koin has a simple logging API to log any Koin activity
/// (allocation, lookup ...) Koin proposes some implementation of logging,
/// in function of the target platform:
///
/// * `PrintLogger` - directly log into console (included in `koin-core`)
/// * `EmptyLogger` - log nothing (included in `koin-core`)
///
/// ## Set logging at start
///
/// By default Koin use the `EmptyLogger`. You can use directly
/// the `PrintLogger` as following:
///
/// ```dart
/// startKoin((app){
///    app.printLogger(level: Level.info);
///  });
/// ```
abstract class Logger {
  final Level level;

  const Logger([this.level = Level.info]);

  static Logger logger = Logger.print(Level.debug);

  void log(Level level, String msg);

  void isAtLog(Level level, String msg, Level isAtLevel) {
    if (isAt(isAtLevel)) {
      log(level, msg);
    }
  }

  factory Logger.empty(Level level) => _EmptyLogger(level);
  factory Logger.print(Level level) => _PrintLogger(level);

  /// Logs [msg] at [Level.debug] if this logger is at that level.
  void debug(String msg) {
    if (isAt(Level.debug)) log(Level.debug, msg);
  }

  void isAtdebug(String msg, Level isAtLevel) {
    isAtLog(Level.debug, msg, isAtLevel);
  }

  void isAtInfo(String msg, Level isAtLevel) {
    isAtLog(Level.info, msg, isAtLevel);
  }

  /// Logs [msg] at [Level.info] if this logger is at that level.
  void info(String msg) {
    if (isAt(Level.info)) log(Level.info, msg);
  }

  /// Logs [msg] at [Level.error] if this logger is at that level.
  void error(String msg) {
    if (isAt(Level.error)) log(Level.error, msg);
  }

  /// Whether messages of [level] are logged by this logger.
  ///
  /// True when [level] is this logger's level or a more severe one;
  /// always false for [Level.none].
  bool isAt(Level level) =>
      level != Level.none &&
      this.level != Level.none &&
      level.index >= this.level.index;
}

class _EmptyLogger extends Logger {
  const _EmptyLogger(super.loglevel);

  @override
  bool isAtLog(Level level, String msg, Level isAtLevel) => false;

  @override
  void log(Level level, String message) {}

  @override
  bool isAt(Level level) => false;
}

class _PrintLogger extends Logger {
  const _PrintLogger(super.loglevel);

  @override
  void log(Level level, String msg) {
    print('[${parse(level)}] $koinTage $msg');
  }

  String parse(Object? enumItem) {
    if (enumItem == null) return 'LogLevel';
    return enumItem.toString().split('.')[1];
  }
}

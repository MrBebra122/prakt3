import 'dart:io';
import 'dart:math';
import 'dart:convert';

enum ShotResult { miss, hit, sunk }

class Cell {
  String symbol;
  bool isShip;
  bool isHit;
  Cell({this.symbol = '·', this.isShip = false, this.isHit = false});
}

class Ship {
  final List<Point<int>> positions;
  bool sunk = false;
  Ship(this.positions);
}

class Stats {
  int hits = 0;
  int misses = 0;
  int shipsSunk = 0;
  int shipsLost = 0;
  int get totalShots => hits + misses;
  @override
  String toString() {
    return 'Попаданий: $hits, Промахов: $misses, Потоплено кораблей: $shipsSunk, Потеряно кораблей: $shipsLost, Выстрелов: $totalShots';
  }
}

class Board {
  static const int size = 10;
  final List<List<Cell>> grid =
      List.generate(size, (_) => List.generate(size, (_) => Cell()));

  final List<Ship> ships = [];

  bool _canPlaceShip(int x, int y, int shipSize, bool horizontal) {
    if (horizontal) {
      if (x + shipSize - 1 >= Board.size) return false;
    } else {
      if (y + shipSize - 1 >= Board.size) return false;
    }
    for (int i = 0; i < shipSize; i++) {
      int nx = x + (horizontal ? i : 0);
      int ny = y + (horizontal ? 0 : i);
      if (grid[ny][nx].isShip) return false;
    }
    return true;
  }

  void _placeShip(int x, int y, int shipSize, bool horizontal) {
    final positions = <Point<int>>[];
    for (int i = 0; i < shipSize; i++) {
      int nx = x + (horizontal ? i : 0);
      int ny = y + (horizontal ? 0 : i);
      grid[ny][nx].isShip = true;
      positions.add(Point(nx, ny));
    }
    ships.add(Ship(positions));
  }

  void placeShipsRandomly() {
    final random = Random();
    final List<int> shipSizes = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1];

    for (int shipSize in shipSizes) {
      bool placed = false;
      int attempts = 0;
      while (!placed && attempts < 1000) {
        attempts++;
        bool horizontal = random.nextBool();
        int maxX = horizontal ? Board.size - shipSize : Board.size - 1;
        int maxY = horizontal ? Board.size - 1 : Board.size - shipSize;
        int x = random.nextInt(maxX + 1);
        int y = random.nextInt(maxY + 1);

        if (_canPlaceShip(x, y, shipSize, horizontal)) {
          _placeShip(x, y, shipSize, horizontal);
          placed = true;
        }
      }
      if (!placed) {

        throw Exception('Не удалось разместить корабль размера $shipSize случайно.');
      }
    }
  }

  void placeShipsManually() {
    final shipSizes = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1];
    display();

    for (int shipSize in shipSizes) {
      bool placed = false;
      while (!placed) {
        stdout.writeln('\nРазмещение корабля длиной $shipSize');
        stdout.write('Введите координаты начала (x y): ');
        var input = stdin.readLineSync();
        if (input == null) continue;
        var parts = input.trim().split(RegExp(r'\s+'));
        if (parts.length != 2) {
          stdout.writeln('Нужно ввести два числа через пробел (x y).');
          continue;
        }

        int? x = int.tryParse(parts[0]);
        int? y = int.tryParse(parts[1]);
        if (x == null || y == null) {
          stdout.writeln('Некорректный ввод координат.');
          continue;
        }

        stdout.write('Ориентация (h — горизонтально, v — вертикально): ');
        var dir = stdin.readLineSync()?.toLowerCase();
        bool horizontal = dir == 'h';

        if (_canPlaceShip(x, y, shipSize, horizontal)) {
          _placeShip(x, y, shipSize, horizontal);
          display();
          placed = true;
        } else {
          stdout.writeln('Нельзя разместить корабль в этой позиции.');
        }
      }
    }
  }

  void display({bool hideShips = false}) {
    stdout.writeln('  0 1 2 3 4 5 6 7 8 9');
    for (int y = 0; y < size; y++) {
      stdout.write('$y ');
      for (int x = 0; x < size; x++) {
        var cell = grid[y][x];
        if (cell.isHit && cell.isShip) {
          stdout.write('X ');
        } else if (cell.isHit && !cell.isShip) {
          stdout.write('o ');
        } else if (cell.isShip && !hideShips) {
          stdout.write('■ ');
        } else {
          stdout.write('· ');
        }
      }
      stdout.writeln();
    }
  }

  ShotResult shoot(int x, int y) {
    if (x < 0 || y < 0 || x >= size || y >= size) return ShotResult.miss;
    var cell = grid[y][x];
    if (cell.isHit) return ShotResult.miss;
    cell.isHit = true;
    if (!cell.isShip) return ShotResult.miss;

    for (var ship in ships) {
      for (var pos in ship.positions) {
        if (pos.x == x && pos.y == y) {
          bool allHit = true;
          for (var p in ship.positions) {
            if (!grid[p.y][p.x].isHit) {
              allHit = false;
              break;
            }
          }
          if (allHit) {
            ship.sunk = true;
            return ShotResult.sunk;
          } else {
            return ShotResult.hit;
          }
        }
      }
    }
    return ShotResult.hit;
  }

  bool allShipsSunk() {
    for (var ship in ships) {
      if (!ship.sunk) return false;
    }
    return true;
  }

  int totalShips() => ships.length;

  int shipsRemaining() {
    int cnt = 0;
    for (var ship in ships) {
      if (!ship.sunk) cnt++;
    }
    return cnt;
  }

  int countShipCells() {
    int cnt = 0;
    for (var row in grid) {
      for (var c in row) {
        if (c.isShip) cnt++;
      }
    }
    return cnt;
  }
}

abstract class Player {
  final String name;
  final Board board = Board();
  final Stats stats = Stats();
  Player(this.name);
  Point<int> getMove();
}

class HumanPlayer extends Player {
  HumanPlayer(super.name);
  @override
  Point<int> getMove() {
    while (true) {
      stdout.write('$name, введите координаты выстрела (x y): ');
      var input = stdin.readLineSync();
      if (input == null) continue;
      var parts = input.trim().split(RegExp(r'\s+'));
      if (parts.length != 2) continue;
      var x = int.tryParse(parts[0]);
      var y = int.tryParse(parts[1]);
      if (x == null || y == null) continue;
      if (x >= 0 && x < Board.size && y >= 0 && y < Board.size) {
        return Point(x, y);
      } else {
        stdout.writeln('Некорректные координаты.');
      }
    }
  }
}

class AIPlayer extends Player {
  final Random random = Random();
  final List<Point<int>> used = [];
  AIPlayer(super.name);

  @override
  Point<int> getMove() {
    Point<int> move;
    do {
      move = Point(random.nextInt(Board.size), random.nextInt(Board.size));
    } while (used.contains(move));
    used.add(move);
    stdout.writeln('$name стреляет в ${move.x}, ${move.y}');
    return move;
  }
}

class Game {
  final Player player1;
  final Player player2;

  Game(this.player1, this.player2);

  void start() {
    stdout.writeln('\n--- Расстановка кораблей ---');
    if (player1 is HumanPlayer) {
      stdout.writeln('Игрок ${player1.name} расставляет корабли.');
      player1.board.placeShipsManually();
    } else {
      player1.board.placeShipsRandomly();
    }

    if (player2 is HumanPlayer) {
      stdout.writeln('Игрок ${player2.name} расставляет корабли.');
      player2.board.placeShipsManually();
    } else {
      player2.board.placeShipsRandomly();
    }

    player1.stats.shipsLost = 0;
    player2.stats.shipsLost = 0;

    final int totalShipsPlayer1 = player1.board.totalShips();
    final int totalShipsPlayer2 = player2.board.totalShips();

    stdout.writeln('\n--- Игра началась! ---');
    bool player1Turn = true;

    while (true) {
      var attacker = player1Turn ? player1 : player2;
      var defender = player1Turn ? player2 : player1;

      stdout.writeln('\nПоле противника (скрыто):');
      defender.board.display(hideShips: true);

      var move = attacker.getMove();
      var result = defender.board.shoot(move.x, move.y);

      if (result == ShotResult.miss) {
        attacker.stats.misses++;
        stdout.writeln('Мимо!');
      } else if (result == ShotResult.hit) {
        attacker.stats.hits++;
        stdout.writeln('Попадание!');
      } else if (result == ShotResult.sunk) {
        attacker.stats.hits++;
        attacker.stats.shipsSunk++;
        defender.stats.shipsLost++;
        stdout.writeln('Корабль потоплен!');
      }

      if (defender.board.allShipsSunk()) {
        stdout.writeln('\n${attacker.name} победил!');
        attacker.stats.shipsLost = attacker.stats.shipsLost;
        defender.stats.shipsLost = defender.stats.shipsLost;

        _saveAndShowStats(player1, player2, totalShipsPlayer1, totalShipsPlayer2, attacker);
        break;
      }

      player1Turn = !player1Turn;
    }
  }

  void _saveAndShowStats(Player p1, Player p2, int total1, int total2, Player winner) {
    int p1Remaining = p1.board.shipsRemaining();
    int p2Remaining = p2.board.shipsRemaining();

    String consoleText = '\n--- СТАТИСТИКА ИГРЫ ---\n';
    consoleText += '${p1.name} (кораблей осталось: $p1Remaining/$total1): ${p1.stats}\n';
    consoleText += '${p2.name} (кораблей осталось: $p2Remaining/$total2): ${p2.stats}\n';
    consoleText += 'Победитель: ${winner.name}\n';
    consoleText += '-------------------------\n';
    stdout.writeln(consoleText);

    String fileText = '=== Игра ${DateTime.now().toIso8601String()} ===\n';
    fileText += '${p1.name}:\n';
    fileText += '  Кораблей всего: $total1\n';
    fileText += '  Кораблей осталось: $p1Remaining\n';
    fileText += '  ${p1.stats}\n';
    fileText += '\n';
    fileText += '${p2.name}:\n';
    fileText += '  Кораблей всего: $total2\n';
    fileText += '  Кораблей осталось: $p2Remaining\n';
    fileText += '  ${p2.stats}\n';
    fileText += '\n';
    fileText += 'Победитель: ${winner.name}\n';
    fileText += '-------------------------\n\n';

    _appendStatsToFile('game_stats', 'stats.txt', fileText);
  }

  void _appendStatsToFile(String dirName, String fileName, String content) {
    try {
      final dir = Directory(dirName);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      file.writeAsStringSync(content, mode: FileMode.append, encoding: utf8);
      stdout.writeln('Статистика сохранена в ${dir.path}${Platform.pathSeparator}$fileName');
    } catch (e) {
      stdout.writeln('Ошибка при записи статистики: $e');
    }
  }
}

void main() {
  stdout.writeln('МОРСКОЙ БОЙ');
  stdout.writeln('1 — Играть против компьютера');
  stdout.writeln('2 — Играть вдвоем');
  stdout.write('Выбор: ');
  var choice = stdin.readLineSync();

  late Game game;
  if (choice == '2') {
    game = Game(HumanPlayer('Игрок 1'), HumanPlayer('Игрок 2'));
  } else {
    game = Game(HumanPlayer('Игрок'), AIPlayer('Компьютер'));
  }

  game.start();

  stdout.writeln('\nСыграть снова? (y/n)');
  if (stdin.readLineSync()?.toLowerCase() == 'y') {
    main();
  } else {
    stdout.writeln('До встречи!');
  }
}

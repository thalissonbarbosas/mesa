import 'package:flutter/material.dart';

import '../games.dart';
import '../models.dart';
import 'categories_screen.dart';
import 'counter_screen.dart';
import 'duel_screen.dart';
import 'sheet_screen.dart';

Widget screenFor(Session s) {
  switch (gameById(s.gameId).engine) {
    case Engine.duel:
      return DuelScreen(sessionId: s.id);
    case Engine.counter:
      return CounterScreen(sessionId: s.id);
    case Engine.sheet:
      return SheetScreen(sessionId: s.id);
    case Engine.categories:
      return CategoriesScreen(sessionId: s.id);
  }
}

void openSession(BuildContext context, Session s, {bool replace = false}) {
  final route = MaterialPageRoute(builder: (_) => screenFor(s));
  if (replace) {
    Navigator.pushReplacement(context, route);
  } else {
    Navigator.push(context, route);
  }
}

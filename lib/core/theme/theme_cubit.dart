import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_theme.dart';

/// Simple cubit that holds the current [ThemeData].
/// This allows us to centralize all theme changes in one place and
/// keep widgets free from repeated style declarations.
class ThemeCubit extends Cubit<ThemeData> {
  ThemeCubit() : super(AppTheme.theme);

  void setTheme(ThemeData theme) => emit(theme);

  void reset() => emit(AppTheme.theme);
}

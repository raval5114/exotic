part of 'homepage_bloc.dart';

@immutable
sealed class HomepageEvent {}

final class HomePageAdImagesFetchingEvent extends HomepageEvent {}

final class HomePageCategoriesFetchingEvent extends HomepageEvent {
  final List<Category> categories;

  HomePageCategoriesFetchingEvent({required this.categories});
}

final class HomePageSectionFetchingEvent extends HomepageEvent {
  final List<Map<String, dynamic>> productsitmes;

  HomePageSectionFetchingEvent({required this.productsitmes});
}

final class HomepageApiFetcingEvent extends HomepageEvent {
  final String Slug;

  /// Skip the 15 s throttle (pull-to-refresh, app resume).
  final bool force;

  /// Don't re-emit the cached copy (background refresh of the visible tab).
  final bool silent;
  HomepageApiFetcingEvent({required this.Slug, this.force = false, this.silent = false});
}

final class HomepagePagesFetchingEvent extends HomepageEvent {}

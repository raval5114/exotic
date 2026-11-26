import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:exotic/data/domains/homesrceen/homepage/homepage.dart';
import 'package:exotic/data/models/categories.dart';
import 'package:exotic/utils/injection.dart';
import 'package:flutter/material.dart';
import 'package:meta/meta.dart';
part 'homepage_event.dart';
part 'homepage_state.dart';

class HomepageBloc extends Bloc<HomepageEvent, HomepageState> {
  HomepageBloc() : super(HomepageInitial()) {
    final Map<String, Map<String, dynamic>> _pagesCache = {};
    final Map<String, bool> _loading = {};
    final Map<String, DateTime> _fetchedAt = {};
    const _revalidateAfter = Duration(seconds: 15);
    var _tabsShown = false;
    String? _tabsJson;
    on<HomePageCategoriesFetchingEvent>((event, emit) async {
      print(" EVENT: HomePageCategoriesFetchingEvent received");
      emit(HomepageLoadingState());
      try {
        final categories = event.categories;
        final filteredCat = categories.where((e) => e.parentId == "0").toList();
        print(" Fetched categories: ${filteredCat.length}");
        emit(HomePageCategoriesFetchedState(categories: filteredCat));
        print(" STATE: HomePageCategoriesFetchedState emitted");
      } catch (e) {
        emit(HomepageErrorState(errMsg: e.toString()));
      }
    });
    // Product sections already receive their data from the page payload —
    // no artificial delay / global loading state (that made every section
    // and the category grid flash a shimmer).
    on<HomePageSectionFetchingEvent>((event, emit) {});

    // ── Admin-managed screens: stale-while-revalidate ──────────────────────
    on<HomepageApiFetcingEvent>((event, emit) async {
      final slug = event.Slug;
      final repo = getit<HomePageRepo>();

      // 1) Show what we have right away (memory → disk), otherwise a shimmer.
      final shown = _pagesCache[slug] ?? repo.cachedPage(slug);
      if (shown != null) {
        _pagesCache[slug] = shown;
        if (!event.silent) emit(HomepageApiFetchedState(slug: slug, data: shown));
      } else {
        emit(HomepageTabLoadingState(slug));
      }

      // 2) Revalidate with the server (throttled unless forced).
      final last = _fetchedAt[slug];
      final fresh = last != null && DateTime.now().difference(last) < _revalidateAfter;
      if ((fresh && !event.force && shown != null) || _loading[slug] == true) {
        emit(HomepageTabRefreshedState(slug));
        return;
      }

      _loading[slug] = true;
      try {
        final data = await repo.fetchPage(slug);
        _fetchedAt[slug] = DateTime.now();
        final changed = shown == null || jsonEncode(data) != jsonEncode(shown);
        if (changed) {
          _pagesCache[slug] = data;
          emit(HomepageApiFetchedState(slug: slug, data: data));
        }
      } catch (e) {
        debugPrint('Homepage "$slug" refresh failed: $e');
        if (shown == null) {
          emit(HomepageTabErrorState(slug, 'Unable to load this page. Check your internet and try again.'));
        }
      } finally {
        _loading[slug] = false;
        emit(HomepageTabRefreshedState(slug));
      }
    });

    on<HomepagePagesFetchingEvent>((event, emit) async {
      final repo = getit<HomePageRepo>();
      // Saved tabs first so the home screen opens instantly.
      if (!_tabsShown) {
        final cached = await repo.cachedTabs();
        if (cached.isNotEmpty) {
          _tabsShown = true;
          _tabsJson = jsonEncode(cached);
          emit(HomepagePagesFetchedState(data: cached));
        }
      }
      try {
        final data = await repo.getHomepageTabsData();
        final json = jsonEncode(data);
        if (json != _tabsJson) {
          _tabsJson = json;
          _tabsShown = true;
          emit(HomepagePagesFetchedState(data: data));
        }
      } catch (e) {
        if (!_tabsShown) emit(HomepageErrorState(errMsg: e.toString()));
      }
    });
  }
}

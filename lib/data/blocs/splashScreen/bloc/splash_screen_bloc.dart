import 'package:bloc/bloc.dart';
import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/data/domains/auth/auth.dart';
import 'package:exotic/data/domains/brands/brands.dart';
import 'package:exotic/data/domains/homesrceen/categories/categories.dart';
import 'package:exotic/data/domains/product.dart';
import 'package:exotic/data/models/categories.dart';
import 'package:exotic/data/models/user.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:exotic/utils/injection.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'splash_screen_event.dart';
part 'splash_screen_state.dart';

class SplashScreenBloc extends Bloc<SplashScreenEvent, SplashScreenState> {
  SplashScreenBloc() : super(SplashScreenInitial()) {
    AuthService auth = AuthService();
    SharedPreferences _prefs;
    on<SplashScreenInitialEvent>((event, emit) async {
      await Future.delayed(Duration(seconds: 2));
      emit(SplashScreenLoadingState());
      try {
        _prefs = await SharedPreferences.getInstance();

        // 1) Preferred: saved login token → validate with the server
        Map<String, dynamic>? data;
        final token = await SessionStore.token();
        if (token != null && token.isNotEmpty) {
          try {
            final me = await ApiClient.instance.get('auth/me.php');
            data = {'status': 'success', 'user': (me['data'] as Map)['user']};
          } on ApiException catch (e) {
            if (e.isUnauthenticated) await SessionStore.clear();
            debugPrint("Token check failed during splash: $e");
          }
        }

        // 2) Legacy installs: one-time migration from stored credentials
        if (data == null) {
          final email = _prefs.getString('email') ?? "";
          final password = _prefs.getString('password') ?? "";
          if (email.isNotEmpty && password.isNotEmpty) {
            try {
              data = await auth.loginWithEmail(email: email, password: password);
              await SessionStore.saveToken(data?['token'] as String?);
              if ((data?['token'] as String?)?.isNotEmpty == true) {
                await _prefs.remove('password');
              }
            } catch (e) {
              debugPrint("Login failed during splash: $e");
            }
          }
        }
        data ??= {'status': 'failed'};

        //fetching categories
        final rawData = await getit<CategoriesRepo>().getCategories();

        // Defensive check to ensure we got a list
        if (rawData is! List) {
          throw Exception("Invalid data format from API: Expected List");
        }

        final categories = rawData.map((e) => Category.fromJson(e)).toList();

        if (data!['status'] == "success") {
          print("Yess categories are fetched");
          emit(
            SplashScreenSuccessedState(
              islogged: true,
              data: categories,
              user: User.fromJson(data['user']),
            ),
          );
        } else {
          emit(
            SplashScreenSuccessedState(
              islogged: false,
              data: categories,
              user: User(
                customerId: 0,
                firstName: '',
                lastName: '',
                username: '',
                email: '',
                phone: '',
                profilePhotoUrl: '',
              ),
            ),
          );
        }
      } catch (e) {
        emit(SplashScrennErrorState(errMsg: e.toString()));
      }
    });
    on<ProductFetchingEvent>((event, emit) async {
      emit(SplashScreenLoadingState());
      try {
        List<Map<String, dynamic>> data =
            await getit<ProductService>().fetchProductData();
        debugPrint("data is fetched");
        emit(SplashScreenFetchedState(data: data));
      } catch (e) {
        emit(SplashScrennErrorState(errMsg: e.toString()));
      }
    });
  }
}

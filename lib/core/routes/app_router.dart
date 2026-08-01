import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../injection_container.dart';
import '../../features/app/presentation/pages/app_shell.dart';
import '../../features/app/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/orders/presentation/pages/checkout_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/products/presentation/pages/home_page.dart';
import '../../features/products/presentation/bloc/products_bloc.dart';
import '../../features/products/presentation/pages/product_detail_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';

class AppRouter {
  static GoRouter createRouter(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: GoRouterAuthNotifier(authBloc),
      redirect: (context, state) {
        final authState = authBloc.state;
        final isOnAuth = state.matchedLocation == '/login' ||
            state.matchedLocation == '/register';
        final isOnSplash = state.matchedLocation == '/';

        if ((authState is AuthAuthenticated || authState is AuthGuest) &&
            (isOnAuth || isOnSplash)) {
          return '/home';
        }
        if (authState is AuthUnauthenticated && !isOnAuth && !isOnSplash) {
          return authState.toRegister ? '/register' : '/login';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterPage(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AppShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => const HomePage(),
                  routes: [
                    GoRoute(
                      path: 'product/:id',
                      builder: (context, state) => BlocProvider(
                        create: (_) => sl<ProductsBloc>(),
                        child: ProductDetailPage(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/cart',
                  builder: (context, state) => const CartPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/orders',
                  builder: (context, state) => const OrdersPage(),
                  routes: [
                    GoRoute(
                      path: 'checkout',
                      builder: (context, state) => const CheckoutPage(),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) => const ProfilePage(),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      redirect: (context, state) =>
                          state.extra == null ? '/profile' : null,
                      builder: (context, state) {
                        final user = state.extra as UserEntity;
                        return EditProfilePage(user: user);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class GoRouterAuthNotifier extends ChangeNotifier {
  final AuthBloc _authBloc;

  GoRouterAuthNotifier(this._authBloc) {
    _authBloc.stream.listen((_) => notifyListeners());
  }
}

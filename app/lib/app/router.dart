import "package:auto_route/auto_route.dart";
import "package:desk/app/router.gr.dart";

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType =>
      RouteType.custom(transitionsBuilder: TransitionsBuilders.noTransition);

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: WindowRoute.page, initial: true),
    AutoRoute(page: SignInRoute.page),
  ];
}

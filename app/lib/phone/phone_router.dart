import "package:auto_route/auto_route.dart";
import "package:desk/phone/phone_router.gr.dart";

@AutoRouterConfig()
class PhoneRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: PhoneHomeRoute.page, initial: true),
    AutoRoute(page: PhoneTabRoute.page),
    AutoRoute(page: PhoneMachinesRoute.page),
  ];
}

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchenowl/enums/oidc_provider.dart';
import 'package:kitchenowl/services/api/api_service.dart';

class ServerInfoCubit extends Cubit<ServerInfoState> {
  ServerInfoCubit() : super(const DisconnectedServerInfoState()) {
    ApiService.getInstance().addInfoListener(updateState);
  }

  void updateState() {
    Map<String, dynamic>? data = ApiService.getInstance().serverInfoMap;
    if (data == null) {
      final stored = ApiService.getInstance().storedServerInfoMap;
      emit(DisconnectedServerInfoState(
        shoppinglistOmni: stored?["shoppinglist_omni"] ?? false,
      ));
    } else {
      emit(
        ConnectedServerInfoState.fromJson(
          data,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    ApiService.getInstance().removeInfoListener(updateState);
    return super.close();
  }
}

abstract class ServerInfoState extends Equatable {
  const ServerInfoState();

  /// The server keeps one fixed Omni list per household, hidden by a switch,
  /// and removes items with the single hide commands. Without a current answer
  /// this is taken from the last answer stored for the server.
  bool get shoppinglistOmni;
}

class DisconnectedServerInfoState extends ServerInfoState {
  @override
  final bool shoppinglistOmni;

  const DisconnectedServerInfoState({this.shoppinglistOmni = false});

  @override
  List<Object?> get props => [shoppinglistOmni];
}

class ConnectedServerInfoState extends ServerInfoState {
  final int version;
  final String? build;
  final String? release;
  final int minFrontendVersion;
  final String? privacyPolicyUrl;
  final String? termsUrl;
  final bool openRegistration;
  final bool emailMandatory;
  final bool disableUsernamePasswordLogin;
  final bool llmRecipeGeneration;
  final bool shoppinglistOrdering;
  final bool shoppinglistDefault;
  final bool shoppinglistCategoryOrdering;
  final bool shoppinglistCategoryVisibility;
  final bool shoppinglistShowInAll;
  @override
  final bool shoppinglistOmni;
  final List<OIDCProivder> oidcProvider;

  const ConnectedServerInfoState({
    required this.version,
    this.build,
    this.release,
    required this.minFrontendVersion,
    this.privacyPolicyUrl,
    this.termsUrl,
    this.openRegistration = false,
    this.emailMandatory = false,
    this.disableUsernamePasswordLogin = false,
    this.llmRecipeGeneration = false,
    this.shoppinglistOrdering = false,
    this.shoppinglistDefault = false,
    this.shoppinglistCategoryOrdering = false,
    this.shoppinglistCategoryVisibility = false,
    this.shoppinglistShowInAll = false,
    this.shoppinglistOmni = false,
    this.oidcProvider = const [],
  });

  factory ConnectedServerInfoState.fromJson(Map<String, dynamic> data) {
    List<OIDCProivder> oidcProvider = const [];
    if (data.containsKey('oidc_provider')) {
      oidcProvider = List.from(data['oidc_provider']
          .map((e) => OIDCProivder.parse(e))
          .where((e) => e != null));
    }
    return ConnectedServerInfoState(
      version: data["version"],
      build: data["build"],
      release: data["release"],
      minFrontendVersion: data["min_frontend_version"],
      privacyPolicyUrl: data["privacy_policy"],
      termsUrl: data["terms"],
      openRegistration: data["open_registration"] ?? false,
      emailMandatory: data["email_mandatory"] ?? false,
      disableUsernamePasswordLogin:
          data["disable_username_password_login"] ?? false,
      llmRecipeGeneration: data["llm_recipe_generation"] ?? false,
      shoppinglistOrdering: data["shoppinglist_ordering"] ?? false,
      shoppinglistDefault: data["shoppinglist_default"] ?? false,
      shoppinglistCategoryOrdering:
          data["shoppinglist_category_ordering"] ?? false,
      shoppinglistCategoryVisibility:
          data["shoppinglist_category_visibility"] ?? false,
      shoppinglistShowInAll: data["shoppinglist_show_in_all"] ?? false,
      shoppinglistOmni: data["shoppinglist_omni"] ?? false,
      oidcProvider: oidcProvider,
    );
  }

  @override
  List<Object?> get props => [
        version,
        build,
        release,
        minFrontendVersion,
        privacyPolicyUrl,
        termsUrl,
        openRegistration,
        emailMandatory,
        disableUsernamePasswordLogin,
        llmRecipeGeneration,
        shoppinglistOrdering,
        shoppinglistDefault,
        shoppinglistCategoryOrdering,
        shoppinglistCategoryVisibility,
        shoppinglistShowInAll,
        shoppinglistOmni,
      ];
}

{
  buildDotnetModule,
  dotnetCorePackages,
  fetchgit,
  lib,
  openjpeg,
  python3,
  vips,

  enableAOT ? true,
  enableVIPS ? true,
}:
buildDotnetModule (finalAttrs: {
  pname = "iceshrimp-net";
  version = "2026.2-beta";

  # can't fetchFromForgejo, iceshrimp doesn't offer a source tarball
  src = fetchgit {
    url = "https://iceshrimp.dev/iceshrimp/Iceshrimp.NET";
    tag = "v${finalAttrs.version}";
    hash = "sha256-5X08sf8hrewMerflhV7oK07Se9IPz0MNjjmk/3SOaxo=";
  };

  strictDeps = true;
  __structuredAttrs = true;

  postPatch = ''
    substituteInPlace global.json \
      --replace-fail '"version": "10.0.0"' '"version": "${finalAttrs.dotnet-sdk.version}"'

    substituteInPlace Iceshrimp.Frontend/Core/Services/ApiClient.cs \
      Iceshrimp.Frontend/Core/ControllerModels/UserControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/AnnouncementControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/AdminControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/SearchControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/ProfileControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/NoteControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/DriveControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/ModerationControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/EmojiControllerModel.cs \
      Iceshrimp.Frontend/Core/ControllerModels/SessionControllerModel.cs \
      --replace-fail "QueryString" "Iceshrimp.Frontend.Core.Miscellaneous.QueryString"
  '';

  # to regenerate:
  # clone the repo, checkout to the correct tag
  # $ nix-shell -p dotnetCorePackages.sdk_10_0-source nuget-to-json
  # $ dotnet restore --packages out $dotnetFlags
  # $ nuget-to-json out > /path/to/nixpkgs/pkgs/by-name/ic/iceshrimp-net/deps.json
  # remove
  # {
  #   "pname": "Microsoft.NET.ILLink.Tasks",
  #   "version": "10.0.16",
  #   "hash": "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  # },
  # from deps.json as it's already included in the SDK
  nugetDeps = ./deps.json;

  dotnet-sdk = dotnetCorePackages.sdk_10_0-source.withWorkloads [ "wasm-tools" ];
  dotnet-runtime = dotnetCorePackages.aspnetcore_10_0;

  projectFile = "Iceshrimp.Backend/Iceshrimp.Backend.csproj";

  nativeBuildInputs = lib.optionals enableAOT [
    python3
  ];

  buildInputs = lib.optionals enableVIPS [
    openjpeg
    vips
  ];

  dotnetFlags = [
    "-p:TreatWarningsAsErrors=false"
    "-p:DeterministicSourcePaths=true"
    "-p:OverwriteReadOnlyFiles=true"
    "-p:ContinuousIntegrationBuild=true"
    # TODO: does this happen always or only with one of the flags enabled
    "-p:UseMonoRuntime=false"
  ]
  ++ lib.optionals enableAOT [
    "-p:EnableAOT=true"
  ]
  ++ lib.optionals enableVIPS [
    "-p:BundleNativeDeps=true"
    "-p:EnableLibVips=true"
  ];

  meta = {
    description = "Decentralized and federated social networking service, implementing the ActivityPub standard";
    homepage = "https://iceshrimp.dev/";
    changelog = "https://iceshrimp.dev/iceshrimp/Iceshrimp.NET/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.eupl12;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ poz ];
  };
})

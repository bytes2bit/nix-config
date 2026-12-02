# Firefox: the only browser. Accounts, history, logins and extensions the
# user installs stay in the (mutable) profile.
{ lib, ... }:
{
  programs.firefox = {
    enable = true;

    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DontCheckDefaultBrowser = true;
      OverrideFirstRunPage = "";
      FirefoxHome = {
        SponsoredTopSites = false;
        SponsoredPocket = false;
        Stories = false;
      };
      FirefoxSuggest = {
        SponsoredSuggestions = false;
        ImproveSuggest = false;
      };
      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        SkipOnboarding = true;
      };
    };

    profiles.default = {
      isDefault = true;
      settings = {
        "privacy.globalprivacycontrol.enabled" = true;
        # Native file chooser through xdg-desktop-portal-gtk.
        "widget.use-xdg-desktop-portal.file-picker" = 1;
      };
    };
  };

  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "text/html"
    "application/xhtml+xml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/about"
    "x-scheme-handler/unknown"
  ] (_: "firefox.desktop");
}

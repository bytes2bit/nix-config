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
      # uBlock Origin, installed from addons.mozilla.org on first start and
      # kept updated by Firefox. Blocking ads and trackers also saves CPU,
      # memory and battery on most pages.
      ExtensionSettings."uBlock0@raymondhill.net" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      };
    };

    profiles.default = {
      isDefault = true;
      settings = {
        "privacy.globalprivacycontrol.enabled" = true;
        # Native file chooser through xdg-desktop-portal-gtk.
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        # Decode video on the GPU (VA-API) where the driver allows it.
        "media.ffmpeg.vaapi.enabled" = true;
        # Scrolling that glides and eases out like a Mac's trackpad scrolling.
        "general.smoothScroll.msdPhysics.enabled" = true;
        # Restore the previous session; no sponsored or recommended clutter.
        "browser.startup.page" = 3;
        "browser.toolbars.bookmarks.visibility" = "never";
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.urlbar.suggest.quicksuggest.sponsored" = false;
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

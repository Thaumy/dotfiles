{ pkgs, ... }: with pkgs; [
  gh
  git
  git-lfs
  gitoxide
  git-filter-repo

  (github-desktop.overrideAttrs (_: finalAttrs: {
    src = fetchFromGitHub {
      owner = "Thaumy";
      repo = "guthib-desktop";
      rev = "06db3dd3106701916b7c701ba3ef58671d26e894";
      hash = "sha256-g35hg7wcuO4BXtV41ieSoh40kTzbggmOemD90n9YIxo=";
      fetchSubmodules = true;
      postCheckout = "git -C $out rev-parse HEAD > $out/.gitrev";
    };
    cacheRoot = fetchYarnDeps {
      name = "${finalAttrs.pname}-cache-root";
      yarnLock = finalAttrs.src + "/yarn.lock";
      hash = "sha256-OJDxq1Yep3swLU87YyJz7WfpPzpxo5ISukB4pIwxJBA=";
    };
    cacheApp = fetchYarnDeps {
      name = "${finalAttrs.pname}-cache-app";
      yarnLock = finalAttrs.src + "/app/yarn.lock";
      hash = "sha256-9IWvtItxY6eUa8APuVw5xspSU0BDmtqV+KmUvQYsAeI=";
    };
  }))
]

# SPDX-License-Identifier: MIT

{
  lib,
  fetchFromGitHub,
  fetchNpmDeps,
  fetchPypi,
  makeWrapper,
  nodejs,
  npmHooks,
  python312Packages,
}:

let
  pythonPackages = python312Packages;

  flask-redis = pythonPackages.buildPythonPackage {
    pname = "flask-redis";
    version = "0.4.0";
    pyproject = true;

    src = fetchPypi {
      pname = "flask-redis";
      version = "0.4.0";
      hash = "sha256-4fzMEefqNcKk1owLmqWCJqCY5F6DTWFce2xJKLAd3Ww=";
    };

    build-system = [ pythonPackages.setuptools ];
    dependencies = [
      pythonPackages.flask
      pythonPackages.redis
    ];

    doCheck = false;
    pythonImportsCheck = [ "flask_redis" ];
  };

  pymysql-sa = pythonPackages.buildPythonPackage {
    pname = "pymysql-sa";
    version = "1.0";
    pyproject = true;

    src = fetchPypi {
      pname = "pymysql_sa";
      version = "1.0";
      hash = "sha256-omdrzlFKKbLWq0GIEiWbDC91ZBUKxTRVQgogvXk1MUo=";
    };

    build-system = [ pythonPackages.setuptools ];
    dependencies = [
      pythonPackages.pymysql
      pythonPackages.sqlalchemy
    ];

    doCheck = false;
    pythonImportsCheck = [ "pymysql_sa" ];
  };

  flask-admin-legacy = pythonPackages.buildPythonPackage {
    pname = "flask-admin";
    version = "1.6.1";
    pyproject = true;

    src = fetchPypi {
      pname = "Flask-Admin";
      version = "1.6.1";
      hash = "sha256-JMrir4MramEaAdfcNfQtJmwdbHWkJrhp2MskG3gjM2k=";
    };

    build-system = [ pythonPackages.setuptools ];
    dependencies = [
      pythonPackages.flask
      pythonPackages.wtforms
    ];

    doCheck = false;
    pythonImportsCheck = [ "flask_admin" ];
  };

  runtimeDependencies = with pythonPackages; [
    aiohttp
    alembic
    babel
    blinker
    cachelib
    click
    cryptography
    cssmin
    flask
    flask-admin-legacy
    flask-assets
    flask-babel
    flask-caching
    flask-migrate
    flask-pymongo
    flask-sqlalchemy
    flask-wtf
    gunicorn
    itsdangerous
    jinja2
    jsmin
    markupsafe
    motor
    pymysql
    pyyaml
    redis
    webassets
    werkzeug
    wtforms
    flask-redis
    pymysql-sa
  ];

  runtimePython = pythonPackages.python.withPackages (_: runtimeDependencies);
  buildPython = pythonPackages.python.withPackages (
    _: runtimeDependencies ++ [ pythonPackages.setuptools ]
  );
in
pythonPackages.buildPythonApplication (finalAttrs: {
  pname = "labdiscoveryengine";
  version = "0.6.0-unstable-2026-07-16";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "labsland";
    repo = "labdiscoveryengine";
    rev = "3602aec905ab62899f8dab3bfba924a496c11c2a";
    hash = "sha256-0eVcs8hW09hymvgrCP5a13BEh2QYMOQJkW+3MXwZIuI=";
  };

  npmRoot = "labdiscoveryengine/static";
  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src;
    sourceRoot = "${finalAttrs.src.name}/${finalAttrs.npmRoot}";
    hash = "sha256-aCQ8miRdkgZKn26g06h20aHZ6nKcaPt6Uybg0PRZTLg=";
  };
  npmFlags = [ "--legacy-peer-deps" ];

  nativeBuildInputs = [
    buildPython
    makeWrapper
    nodejs
    npmHooks.npmConfigHook
  ];

  build-system = [ pythonPackages.setuptools ];

  dependencies = runtimeDependencies;

  pythonRelaxDeps = true;
  pythonRemoveDeps = [ "pytest" ];

  preBuild = ''
    export FLASK_APP=autoapp
    export FLASK_CONFIG=default
    export PYTHONPATH="$PWD''${PYTHONPATH:+:$PYTHONPATH}"
    ${buildPython}/bin/python -m flask assets build

    runtime_assets="$TMPDIR/lde-runtime-assets"
    for asset in \
      bootstrap/dist/css/bootstrap.min.css \
      bootstrap/dist/js/bootstrap.min.js \
      @fortawesome/fontawesome-free/css/all.min.css \
      @fortawesome/fontawesome-free/js/all.min.js \
      jquery/dist/jquery.min.js
    do
      install -Dm0644 \
        "$PWD/labdiscoveryengine/static/node_modules/$asset" \
        "$runtime_assets/$asset"
    done

    mkdir -p "$PWD/labdiscoveryengine/static/gen/fontawesome"
    cp -R \
      "$PWD/labdiscoveryengine/static/node_modules/@fortawesome/fontawesome-free/webfonts" \
      "$PWD/labdiscoveryengine/static/gen/fontawesome/webfonts"

    rm -rf "$PWD/labdiscoveryengine/static/node_modules"
    cp -R "$runtime_assets" "$PWD/labdiscoveryengine/static/node_modules"
  '';

  postInstall = ''
    makeWrapper ${runtimePython}/bin/gunicorn \
      $out/bin/labdiscoveryengine-web \
      --prefix PYTHONPATH : "$out/${pythonPackages.python.sitePackages}"
  '';

  doCheck = false;

  pythonImportsCheck = [
    "labdiscoveryengine"
    "labdiscoveryengine.cli"
  ];

  meta = {
    description = "Remote Laboratory Management System";
    homepage = "https://github.com/labsland/labdiscoveryengine";
    license = lib.licenses.agpl3Only;
    mainProgram = "lde";
    platforms = lib.platforms.linux;
  };
})

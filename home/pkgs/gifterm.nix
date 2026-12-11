{ pkgs }:

pkgs.python3Packages.buildPythonApplication {
  pname = "gifterm";
  version = "0.1.0";

  pyproject = true;

  src = pkgs.fetchFromGitHub {
    owner = "cmang";
    repo = "gifterm";
    rev = "master";
    hash = "sha256-y7K2TZYw1CfU+zt1ioV7AQK189+ERf1Vee2qewdtM2c=";
  };

  nativeBuildInputs = with pkgs.python3Packages; [
    setuptools
  ];

  dependencies = with pkgs.python3Packages; [
    pillow
    colorama
  ];

  doCheck = false;

  meta = {
    description = "Render GIFs and images as terminal art and export Durdraw animations";
    homepage = "https://github.com/cmang/gifterm";
    license = pkgs.lib.licenses.bsd3;
    mainProgram = "gifterm";
  };
}


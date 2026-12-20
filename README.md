# Non-Ideal Reactor Plus (NIRP)

[![View NIRP - (Non) Ideal Reactorapp Plus on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://es.mathworks.com/matlabcentral/fileexchange/185035-nirp-non-ideal-reactorapp-plus)

`Non-Ideal Reactor Plus` is a MATLAB/Simulink application for teaching and studying ideal and non-ideal chemical reactors. It combines RTD-based analysis, reactor-performance prediction, convolution and deconvolution of tracer signals, and steady-state process flowsheets in Simulink that mix ideal reactors with reactors described by their residence-time distribution.

This project extends `Non-Ideal-Reactor-App`, the undergraduate thesis application, which in turn builds on the original `ReactorApp` developed at the University of Alicante. NIRP keeps that educational spirit and adds a calculation core independent of the user interface, a Simulink block library for flowsheets, and the convolution and deconvolution workflows. This version is the final one developed for the master's thesis (University of Alicante, December 2026).

## Contents

- **Ideal Reactor Design**: define streams and reaction systems, analyse ideal reactors, and work with reactor arrangements and utilities.
- **RTD Analysis**, with six main tabs:
  1. **RTD Analysis** for residence-time-distribution data and ideal RTD models.
  2. **Prediction Models** for segregation and maximum-mixedness predictions.
  3. **Tanks-in-Series**.
  4. **Dispersion Model**.
  5. **Design & Optimization**, including diagnosis and fitting, reactive-performance comparisons, and optimization.
  6. **Convolution**, with convolution and deconvolution workflows.
- **Flowsheet (Simulink)**: a block library for steady-state flowsheets built from ideal and RTD-based reactors. Its blocks are **Stream**, **CSTR**, **PFR**, **Non-ideal Reactor**, **Mixer**, **Splitter**, **Separator**, **Heater**, **Jacket**, **Recycle**, **Adjust**, and the **Flowsheet** controller.
- **Network RTD (tracer)**: a separate library for linear series/parallel vessel networks and transfer of their exact RTD to the analysis app.
- Solved examples: generatable Simulink example flowsheets (`02_modules/simulink/build_examples.m`) and solved application sessions in `02_modules/saves/`, including the convolution examples `SECT01`-`SECT03` and `SEC02`-`SEC09`.

## Requirements

NIRP was developed and tested with **MATLAB R2025b** and requires:

- Simulink
- Optimization Toolbox
- Global Optimization Toolbox
- Symbolic Math Toolbox
- Curve Fitting Toolbox
- Statistics and Machine Learning Toolbox

Simscape is not required.

## Installation and Launch

### Option 1 — Toolbox (recommended)

Download [`NonIdealReactorPlus.mltbx`](NonIdealReactorPlus.mltbx) from this repository. Install it permanently by double-clicking the file, by choosing **Home > Add-Ons > Install from File** in MATLAB, or by running:

```matlab
matlab.addons.install('NonIdealReactorPlus.mltbx')
```

The installed app is available from the MATLAB **Apps** tab and by running `NonIdealReactorPlus`. Both block libraries are registered in the **Simulink Library Browser** without requiring you to open either library first.

Use the MATLAB Add-On Manager to uninstall or update the toolbox. Installing a newer version replaces the installed version.

### Option 2 — Manual installation

Use the project as a normal MATLAB folder:

1. Download the repository ZIP and extract it to any local folder, or clone the repository with Git.
2. Open MATLAB.
3. In MATLAB, either:
   - set the project folder as the current folder, or
   - add the project folder to the MATLAB path.

Do not use the toolbox and a manual copy at the same time: two copies of NIRP on the MATLAB path can cause MATLAB to run the wrong one.

With a manual installation, open the main launcher once in every MATLAB session before anything else: it adds the application folders to the path. To open a saved flowsheet in a new MATLAB session, open the launcher first. The scripts in `03_tests/examples/` also need it. The toolbox does this by itself.

### Launch through the main launcher

Run:

```matlab
NonIdealReactorPlus
```

The launcher provides **Ideal Reactor Design**, **RTD Analysis**, **Flowsheet (Simulink)**, and **Network RTD (tracer)**. Each flowsheet group can open its block library, restore an example, or create a new model.

### Direct launch after opening the main launcher

Run either reactor application directly:

```matlab
ReactorApp
NonIdealReactorApp
```

## Documentation

User documentation is stored in `02_modules/docs/`. For help inside the applications, use:

- **RTD Analysis**: `Help > User Guide` and `Help > Technical Guide`
- **Ideal Reactor Design**: `Help`
- **Flowsheet (Simulink)** and **Network RTD (tracer)**: the **Help** button of each block dialog

## Verification Scripts

- `scripts/package_toolbox.m`: regenerates `NonIdealReactorPlus.mltbx` in the repository root.
- `scripts/runTests.m`: MATLAB unit and interface tests (set the environment variable `NIRP_SKIP_INTERACTIVE=1` to skip the tests that open windows).
- `03_tests/validation/run_examples.m`: builds and runs the example flowsheets.
- `03_tests/validation/run_validation.m`: compares the flowsheet results with published solutions and independent references.
- `03_tests/validation/run_tracer_validation.m`: validates the Network RTD (tracer) examples.

## Academic Origin and Acknowledgment

This work is rooted in the original `ReactorApp` created by **Isabela Fons** at the **University of Alicante**. The original project should be cited through:

- [Journal article](https://www.sciencedirect.com/science/article/pii/S1749772826000096?ref=pdf_download&fr=RR-2&rr=a1a6adaa1fb8c112)
- [University of Alicante repository (TFG)](https://hdl.handle.net/10045/107785)
- [MathWorks File Exchange project](https://es.mathworks.com/matlabcentral/fileexchange/76917-reactorapp-toolbox?s_tid=prof_contriblnk)

NIRP continues `Non-Ideal-Reactor-App`, the undergraduate thesis by **Javier Berenguer Sabater**:

- [University of Alicante TFG repository entry](https://hdl.handle.net/10045/169730)
- [GitHub repository](https://github.com/JavierBerenguer/Trabajo-Final-de-Grado.git)
- [MathWorks File Exchange project](https://es.mathworks.com/matlabcentral/fileexchange/184241-trabajo-final-de-grado)

## Current NIRP Author

`Non-Ideal Reactor Plus` and its extensions are authored and maintained by **Javier Berenguer Sabater**.

- [GitHub repository](https://github.com/JavierBerenguer/Non-Ideal-Reactor-Plus)
- MathWorks project page   [![View NIRP - (Non) Ideal Reactorapp Plus on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://es.mathworks.com/matlabcentral/fileexchange/185035-nirp-non-ideal-reactorapp-plus)
- University of Alicante master's thesis repository entry: link pending publication.

## License

NIRP is distributed under the [MIT License](LICENSE). The original ReactorApp components retain their [BSD license and copyright notice](license.txt).

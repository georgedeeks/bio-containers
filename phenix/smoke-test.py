"""Small offline CPU checks; no GUI, GPU, downloads or external input data."""
import os
from pathlib import Path
import subprocess
import tempfile

import cctbx
from cctbx import crystal, miller
from iotbx import pdb
import mmtbx.model
from phenix.programs.resolve_cryo_em import Program


def main():
    prefix = Path(os.environ["PHENIX_INSTALL"])
    assert prefix.name == "phenix-2.3-6249", prefix
    assert callable(Program.run)
    symmetry = crystal.symmetry(
        unit_cell=(30, 30, 30, 90, 90, 90), space_group_symbol="P 1"
    )
    reflections = miller.build_set(symmetry, anomalous_flag=False, d_min=3)
    assert reflections.size() > 100
    model_text = (
        "ATOM      1  N   GLY A   1       5.000   5.000   5.000  1.00 20.00           N  \n"
        "ATOM      2  CA  GLY A   1       6.450   5.000   5.000  1.00 20.00           C  \n"
        "ATOM      3  C   GLY A   1       7.000   6.400   5.000  1.00 20.00           C  \n"
        "ATOM      4  O   GLY A   1       6.400   7.400   5.000  1.00 20.00           O  \n"
        "END\n"
    )
    with tempfile.TemporaryDirectory(prefix="phenix-check-") as directory:
        model = mmtbx.model.manager(
            model_input=pdb.input(source_info="offline smoke test", lines=model_text)
        )
        output = Path(directory) / "roundtrip.pdb"
        output.write_text(model.model_as_pdb())
        assert pdb.input(file_name=str(output)).construct_hierarchy().atoms_size() == 4
        result = subprocess.run(
            ["phenix.resolve_cryo_em", "--show-defaults"], cwd=directory,
            check=True, capture_output=True, text=True, timeout=120,
        )
        assert "half_map" in result.stdout, result.stdout + result.stderr
    print("PASS: cctbx calculation, model I/O, resolve_cryo_em Python import and CLI startup")


if __name__ == "__main__":
    main()

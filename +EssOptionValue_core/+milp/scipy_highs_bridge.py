#!/usr/bin/env python3
"""Solve sparse LP/MILP via SciPy bundled HiGHS solver for EssOptionValue."""
import sys
import time
import numpy as np
import scipy
from scipy.io import loadmat, savemat
from scipy.optimize import Bounds, LinearConstraint, linprog, milp


def main() -> None:
    in_path, out_path = sys.argv[1], sys.argv[2]
    data = loadmat(in_path, squeeze_me=False)
    A = data["A"].tocsc()
    c = data["obj"].ravel().astype(float)
    rhs = data["rhs"].ravel().astype(float)
    sense = "".join(chr(int(ch)) for ch in data["sense"].ravel())
    lb = data["lb"].ravel().astype(float)
    ub = data["ub"].ravel().astype(float)
    vtype = "".join(chr(int(ch)) for ch in data["vtype"].ravel())
    mip_rel_gap = float(data["mipGap"].ravel()[0])
    feas_tol = float(data["feasTol"].ravel()[0])

    integrality = np.array([1 if ch in ("B", "I") else 0 for ch in vtype], dtype=int)
    t0 = time.perf_counter()

    if not np.any(integrality):
        lt = np.array([ch == "<" for ch in sense], dtype=bool)
        gt = np.array([ch == ">" for ch in sense], dtype=bool)
        eq = np.array([ch == "=" for ch in sense], dtype=bool)
        A_ub = scipy.sparse.vstack([A[lt, :], -A[gt, :]], format="csc")
        b_ub = np.concatenate([rhs[lt], -rhs[gt]])
        A_eq = A[eq, :]
        b_eq = rhs[eq]
        res = linprog(
            c=c,
            A_ub=A_ub if A_ub.shape[0] > 0 else None,
            b_ub=b_ub if A_ub.shape[0] > 0 else None,
            A_eq=A_eq if A_eq.shape[0] > 0 else None,
            b_eq=b_eq if A_eq.shape[0] > 0 else None,
            bounds=list(zip(lb, ub)),
            method="highs-ds",
            options={"primal_feasibility_tolerance": feas_tol, "dual_feasibility_tolerance": feas_tol},
        )
        elapsed = time.perf_counter() - t0
        pi = np.zeros(A.shape[0], dtype=float)
        if res.success and A_eq.shape[0] > 0 and res.eqlin is not None:
            pi[eq] = np.asarray(res.eqlin.marginals, dtype=float)
        savemat(
            out_path,
            {
                "success": float(bool(res.success)),
                "status": int(res.status),
                "message": str(res.message),
                "x": np.asarray(res.x if res.x is not None else [], dtype=float).reshape(-1, 1),
                "objval": float(res.fun) if res.fun is not None else float("nan"),
                "mipgap": 0.0,
                "runtime": float(elapsed),
                "pi": pi.reshape(-1, 1),
                "scipyVersion": str(scipy.__version__),
            },
        )
    else:
        blc = np.where([ch == "<" for ch in sense], -np.inf, rhs)
        buc = np.where([ch == ">" for ch in sense], np.inf, rhs)
        res = milp(
            c=c,
            integrality=integrality,
            bounds=Bounds(lb, ub),
            constraints=LinearConstraint(A, blc, buc),
            options={"mip_rel_gap": mip_rel_gap, "presolve": True},
        )
        elapsed = time.perf_counter() - t0
        gap = float(res.mip_gap) if getattr(res, "mip_gap", None) is not None else 0.0
        savemat(
            out_path,
            {
                "success": float(bool(res.success)),
                "status": int(res.status),
                "message": str(res.message),
                "x": np.asarray(res.x if res.x is not None else [], dtype=float).reshape(-1, 1),
                "objval": float(res.fun) if res.fun is not None else float("nan"),
                "mipgap": gap,
                "runtime": float(elapsed),
                "pi": np.zeros((0, 1), dtype=float),
                "scipyVersion": str(scipy.__version__),
            },
        )


if __name__ == "__main__":
    main()

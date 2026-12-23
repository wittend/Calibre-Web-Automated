Contributing
============

Development flow
----------------

1. Clone the repository and work on a branch.
2. Keep the scripts aligned with the
   `community-scripts contribution guide <https://community-scripts.org/docs/contribution/readme>`_
   and the repository ``AGENTS.md``: helper functions from ``tools.func`` only,
   no bespoke download or version-check logic, balanced ``msg_info``/``msg_ok``
   blocks, no comments besides the header.
3. Test a change by running the one-line installer from your fork against a
   throwaway container (see Installation, and swap the script base URL for your
   fork).
4. Update ``CHANGES.md`` and, for substantive contributions, ``CONTRIBUTORS.md``.

Upstream submission path
------------------------

New scripts are reviewed in
`community-scripts/DevScripts <https://github.com/community-scripts/DevScripts>`_
before promotion to ProxmoxVE:

1. Open an issue in DevScripts to host the testing thread, then set
   ``var_testurl`` in ``ct/calibre-web-automated.sh`` to that issue.
2. Open the pull request against ``community-scripts/DevScripts`` and fill in
   the template completely, including the upstream source you worked from
   ("steps from the upstream Dockerfile; Calibre official txz; kepubify
   release binary") and the two disclosed deviations (the ``abc`` user and the
   s6 compatibility shims).
3. Address review feedback; apply review suggestions verbatim.
4. After a release period with positive tester feedback, the maintainers
   promote the script to ProxmoxVE.

Documentation
-------------

The ``docs/`` directory builds with Sphinx and the Furo theme:

.. code-block:: bash

    python -m venv .venv && . .venv/bin/activate
    pip install -r docs/requirements.txt
    sphinx-build docs/ docs/_build/html

``.readthedocs.yaml`` configures the ReadTheDocs build the same way.

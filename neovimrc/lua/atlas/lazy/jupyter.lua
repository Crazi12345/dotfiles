  return {
    "kiyoon/jupynium.nvim",
    dependencies = {
        "rcarriga/nvim-notify",
        "stevearc/dressing.nvim",
    },
    ft = { "python", "ipynb" },
    cmd = { "JupyniumStartAndAttach", "JupyniumKernelSelect", "JupyniumFiles" },
    build = "uv pip install . --python=$HOME/.virtualenvs/jupynium/bin/python",
  }

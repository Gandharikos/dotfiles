{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  shellAliases = {
    "lg" = "lazygit";
  };
  cfg = config.my.lazygit;
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  nvimRemoteEdit = pkgs.writeShellScript "lazygit-nvim-remote" ''
    set -eu

    mode="$1"
    shift

    case "$mode" in
      edit)
        target="$1"
        if [ -z "''${NVIM:-}" ]; then
          exec nvim -- "$target"
        fi
        nvim --server "$NVIM" --remote-send "q"
        exec nvim --server "$NVIM" --remote-tab "$target"
        ;;
      edit-at-line)
        line="$1"
        target="$2"
        if [ -z "''${NVIM:-}" ]; then
          exec nvim +"$line" -- "$target"
        fi
        nvim --server "$NVIM" --remote-send "q"
        nvim --server "$NVIM" --remote-tab "$target"
        exec nvim --server "$NVIM" --remote-send ":$line<CR>"
        ;;
      edit-at-line-and-wait)
        line="$1"
        target="$2"
        exec nvim +"$line" -- "$target"
        ;;
      *)
        echo "unknown mode: $mode" >&2
        exit 1
        ;;
    esac
  '';
in
with osConfig.dot.keyboard.keys;
{
  options.my.lazygit = {
    enable = mkEnableOption "lazygit";
  };

  # The theme still supplies the pre-0.66 key. Migrate it before writing read-only YAML.
  options.programs.lazygit.settings = lib.mkOption {
    apply =
      settings:
      if settings ? gui.authorColors then
        settings
        // {
          gui = removeAttrs settings.gui [ "authorColors" ] // {
            theme = (settings.gui.theme or { }) // {
              authorColors = settings.gui.authorColors // (settings.gui.theme.authorColors or { });
            };
          };
        }
      else
        settings;
  };

  config = mkIf cfg.enable {
    programs.lazygit = {
      enable = true;
      enableNushellIntegration = true;
      settings = {
        gui = {
          theme = {
            branchColorPatterns = { };
          };
          scrollHeight = 2;
          scrollPastBottom = true;
          mouseEvents = true;
          skipDiscardChangeWarning = false;
          skipStashWarning = false;
          sidePanelWidth = 0.3333;
          expandFocusedSidePanel = false;
          mainPanelSplitMode = "flexible";
          language = "auto";
          timeFormat = "02 Jan 06 15:04 MST";
          nerdFontsVersion = 3;
          commitLength.show = true;
          skipNoStagedFilesWarning = false;
          showListFooter = true;
          showFileTree = true;
          showRandomTip = true;
          showCommandLog = true;
          showBottomLine = true;
          showIcons = true;
          commandLogSize = 8;
          splitDiff = "auto";
        };
        git = {
          diffRenderers = [
            {
              colorArg = "always";
              command = "${lib.getExe' pkgs.delta "delta"} --dark --paging=never";
              useConfig = false;
            }
          ];
          commit.signOff = false;
          merging = {
            manualCommit = false;
            args = "";
          };
          skipHookPrefix = "WIP";
          autoFetch = true;
          autoRefresh = true;
          branchLogCmd = "git log --graph --color=always --abbrev-commit --decorate --date=relative --pretty=medium {{branchName}} --";
          allBranchesLogCmds = [
            "git log --graph --all --color=always --abbrev-commit --decorate --date=relative  --pretty=medium"
          ];
          overrideGpg = false;
          disableForcePushing = false;
          parseEmoji = false;
          log = {
            order = "topo-order";
            showGraph = "when-maximised";
            showWholeGraph = false;
          };
          diffContextSize = 3;
        };
        update = {
          method = "prompt";
          days = 14;
        };
        refresher = {
          refreshInterval = 10;
          fetchInterval = 60;
        };
        reporting = "undetermined";
        splashUpdatesIndex = 0;
        confirmOnQuit = false;
        quitOnTopLevelReturn = false;
        keybinding = {
          universal = {
            quit = "q";
            quit-alt1 = "<c-c>";
            return = "<esc>";
            quitWithoutChangingDirectory = "Q";
            togglePanel = "<tab>";
            prevItem = "<up>";
            nextItem = "<down>";
            prevPage = ",";
            nextPage = ".";
            gotoTop = "<";
            gotoBottom = ">";
            prevBlock = "<left>";
            nextBlock = "<right>";
            nextBlock-alt2 = "<tab>";
            prevBlock-alt2 = "<backtab>";
            jumpToBlock = [
              "1"
              "2"
              "3"
              "4"
              "5"
            ];
            startSearch = "/";
            optionMenu = "x";
            optionMenu-alt1 = "?";
            select = "<space>";
            goInto = "<enter>";
            confirm = "<enter>";
            confirm-alt1 = "y";
            remove = "d";
            new = "a";
            scrollUpMain = "<pgup>";
            scrollDownMain = "<pgdown>";
            # scrollUpMain-alt1 = "I";
            # scrollDownMain-alt1 = "E";
            scrollUpMain-alt2 = "<c-u>";
            scrollDownMain-alt2 = "<c-d>";
            executeShellCommand = ":";
            createRebaseOptionsMenu = "m";
            pushFiles = "P";
            pullFiles = "p";
            refresh = "R";
            createPatchOptionsMenu = "<c-p>";
            nextTab = "]";
            prevTab = "[";
            nextScreenMode = "+";
            prevScreenMode = "_";
            undo = "u";
            redo = "<c-r>";
            filteringMenu = "<c-f>";
            diffingMenu = "W";
            diffingMenu-alt = "<c-e>";
            copyToClipboard = "Y";
            openRecentRepos = "<c-o>";
            submitEditorText = "<enter>";
            appendNewline = "<a-enter>";
            extrasMenu = "@";
            toggleWhitespaceInDiffView = "<c-w>";
            increaseContextInDiffView = "}";
            decreaseContextInDiffView = "{";
            prevItem-alt = k;
            nextItem-alt = j;
            scrollLeft = H;
            scrollRight = L;
            prevBlock-alt = h;
            nextBlock-alt = l;
            nextMatch = n;
            prevMatch = N;
            edit = e;
            openFile = o;
          };
          status = {
            checkForUpdate = "U";
            recentRepos = "<enter>";
            allBranchesLogGraph = "a";
          };
          files = {
            commitChanges = "c";
            commitChangesWithoutHook = "w";
            amendLastCommit = "A";
            commitChangesWithEditor = "C";
            refreshFiles = "r";
            stashAllChanges = "s";
            viewStashOptions = "S";
            toggleStagedAll = "a";
            viewResetOptions = "D";
            fetch = "f";
            toggleTreeView = "`";
            openMergeOptions = "M";
            openStatusFilter = "<c-b>";
            ignoreFile = if osConfig.dot.keyboard.layout == "colemak" then "i" else "I";
          };
          branches = {
            copyPullRequestURL = "<c-y>";
            checkoutBranchByName = "c";
            forceCheckoutBranch = "F";
            rebaseBranch = "r";
            renameBranch = "R";
            mergeIntoCurrentBranch = "M";
            fastForward = "f";
            pushTag = "P";
            setUpstream = "U";
            fetchRemote = "f";
            createPullRequest = o;
            viewPullRequestOptions = O;
            viewGitFlowOptions = if osConfig.dot.keyboard.layout == "colemak" then "I" else "i";
          };
          commits = {
            squashDown = "s";
            renameCommit = "r";
            renameCommitWithEditor = "R";
            viewResetOptions = "g";
            markCommitAsFixup = "f";
            createFixupCommit = "F";
            squashAboveCommits = "S";
            moveDownCommit = "<c-n>";
            moveUpCommit = "<c-p>";
            amendToCommit = "A";
            resetCommitAuthor = "a";
            pickCommit = "p";
            revertCommit = "t";
            cherryPickCopy = "c";
            cherryPickCopyRange = "C";
            pasteCommits = "v";
            tagCommit = "T";
            checkoutCommit = "<space>";
            resetCherryPick = "<c-r>";
            copyCommitAttributeToClipboard = "y";
            openLogMenu = "<c-l>";
            openInBrowser = "B";
          };
        };
        os = {
          # Keep the nvim-remote preset for its $NVIM-aware suspend behavior, but
          # override the commands with a shell-agnostic wrapper because LazyGit's
          # built-in Nushell template still uses the removed `get -i` flag.
          editPreset = "nvim-remote";
          edit = "${nvimRemoteEdit} edit {{filename}}";
          editAtLine = "${nvimRemoteEdit} edit-at-line {{line}} {{filename}}";
          editAtLineAndWait = "${nvimRemoteEdit} edit-at-line-and-wait {{line}} {{filename}}";
          openDirInEditor = "${nvimRemoteEdit} edit {{dir}}";
          open = "open {{filename}}";
          openLink = "open {{link}}";
        };
        disableStartupPopups = false;
        customCommands = [
          {
            key = "<c-b>";
            command = "gh browse";
            context = "files";
          }
          {
            key = "<c-b>";
            command = ''gh browse "{{.SelectedLocalCommit.Sha}}"'';
            context = "files";
          }
        ];
        services = { };
        notARepository = "skip";
        promptToReturnFromSubprocess = true;
      };
    };

    home = {
      inherit shellAliases;
    };
  };
}

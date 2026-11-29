{
  config,
  ...
}:
{
  # have polkit log all actions
  security = {
    polkit = {
      enable = true;
      enablePkexecWrapper = config.dot.security.privilege != "run0";
    };

    # this should only be installed on graphical desktop.
    soteria.enable =
      config.dot.profiles.graphical.enable
      && !config.dot.gui.session.cosmic.enable
      && config.dot.gui.session.shell != "noctalia";
  };
}

/**
  Firefox with German and British English language packs.

  Firefox's own media session integration is switched off: Plasma Browser Integration already
  publishes every playing tab as a media player, and only it can leave out sites on its media
  controls block list (such as a dashboard that loops silent audio to keep the screen on). With
  both active, a tab shows up twice, once without the block list applied, on the desktop and on
  every phone connected through KDE Connect.
*/
{ ... }:

{
  programs.firefox = {
    enable = true;
    languagePacks = [
      "de"
      "en-GB"
    ];
    preferences."media.hardwaremediakeys.enabled" = false;
  };
}

# The theme manifest. Adding a theme here is all it takes for it to show up in
# `theme-switch list`, the picker and the host default enum.
#
# The primary image goes on the primary monitor and seeds the colour palette
# (the source colour is the sourceColorIndex-th most dominant colour in it).
# A theme without a secondary image shows its primary one on every monitor.
{
  ocean = {
    primary = ./wallpapers/vagabond-water.jpg;
    secondary = ./wallpapers/zoro-luffy-ocean.jpg;
    sourceColorIndex = 1;
  };

  eclipse = {
      primary = ./wallpapers/berserk-eclipse.png;
      sourceColorIndex = 3;
  };
}

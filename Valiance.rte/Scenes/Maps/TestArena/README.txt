TEST ARENAS

The campaign's one map in three stages, to look at and to change. The wooden pieces are first drafts, drawn in the game's palette.

HOW TO LOOK AT THEM
  To fight in one:  start the "test-arena" activity and pick test-arena-1, 2 or 3.
  To change one:    open the Scene Editor and load it. The crowd goes by the map's name, a copy with another name has none.
  The earth is in test-arena-1.png to 3.png here (keep the palette, the colours are materials). The placed pieces are in TestArena.ini.
  The pieces and their pictures are in Scenes/Objects/Tournament.

THE THREE STAGES
  test-arena-1  village green: worn grass, two small stands, no ditches: the drawbridges only close the way out
  test-arena-2  town fair: roofed stand and full benches, an empty ditch under each drawbridge (can be climbed out of)
  test-arena-3  royal tournament: cloth roofs, coats of arms, the king's box, stakes in the ditches

THE PIECES (all called "Tournament ..." in the game, pictures by name)
  GatehouseLeft, GatehouseRight   96 x 264, tower with its drawbridge attached. FG is solid, BG is behind people, Mat is the material
  Drawbridge, Hinge               104 x 12 and 12 x 12, the moving part. The hinge is 47 px left of the middle of the bridge
  RoofWood, RoofCloth, RoofBlue   108 x 100, roofs for the towers and single stands
  Stand, StandTall                96 x 168 and 96 x 192, two rows of people: back row stands 24 px from the top, front row 42 px
  StandWall                       96 x 76, back wall for a roofed stand
  StandRoofWood, StandRoofCloth   204 x 100, roofs for two stands side by side
  FrontPlain, FrontTown, FrontCloth, FrontTowerLeft, FrontTowerRight   96 x 28, railings in front of the crowd
  Fence 96 x 40, Pennant 40 x 120, Stakes 24 x 24, PitShallow, Pit, PitDeep 104 wide

MEASUREMENTS, IN PIXELS
  Whole map           1920 x 1080. The extra is there so fighters can start off screen and bigger screens see no border.
  Picture             960 x 540 in the middle, from x 480, y 270. Everything below is counted from that corner.
  Fighter             about 45 high
  Floor               y 432, moves up and down by a pixel or two
  Towers              x 0 to 92 and 868 to 960, the way through is 96 high, people stand at y 264
  Ditches             x 102 to 190 and 770 to 858, 48 deep in test-arena-2, 72 deep in test-arena-3
  Crowd               front row stands at y 306, back row at y 288, king's box 24 higher

WORTH KNOWING
  The crowd and the railings are put in by TestArena.lua, so they don't show up in the editor.
  The drawbridges are worked by the activity too. They don't react to people walking past.
  An invisible wall keeps fighters off the towers during a fight.

# Life simulation: what connects to what

    Geographic engine (.place) --> doors, homes, stations, runways, street graph
         |            |                     |
         v            v                     v
      World        Traffic/Brain          Life ---- jobs.json
    (Godot)       (citizens at        (rooms, jobs, bank, home,
         ^         home and work)      food, tickets, hospital)
         |                                  |
    Blender models                     GameState --> save.json
         ^
    BodySync (webcam) --> GameInput --> player, vehicles, planes

| Phase of the plan | State |
|---|---|
| Player needs, home, sleep, food, clothes | works: food and rest go down each day |
| Jobs and salary | works: 13 jobs, promotion after every 4 good shifts |
| Bank | works: one account, deposit, withdraw, history |
| Health | works: hospital with a bill after every knock-out |
| Transport | works: buses, trains, metro, planes to fly or ride |
| Education | small: you can teach and study at a school or college |
| Business, farming, loans, courts, marriage, multiplayer | not started |

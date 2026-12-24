# People (Citizen AI)

Every place has 120 residents. Each one has a name, age look, language, five traits, six needs, a job with hours, a home, a family, a workplace, friends, a memory of news and of you, and a plan for today. Who lives and works where is invented; the workplaces themselves are mapped.

One shared framework runs everybody. There is no program per person and no online AI.

| Part | File | What it does |
|---|---|---|
| Mind | `game/systems/ai/brain.gd` | Traits, needs, scoring of about 40 actions (utility AI), reactions to danger, kindness and crime |
| Day | `game/systems/ai/citizens.gd` | Jobs, households, today's plan, the simulation of people who are far away, meetings, gossip, saving |
| Body | `game/scripts/npc.gd` | Only near you: walks the plan along the real streets, talks, works, helps, flees, fights |
| Street | `game/systems/traffic.gd` | Who gets a body, vehicles, bus lines, police, pickpockets |

**Near and far.** Within about 80 m a person has a body. Farther away only a position moves along the same street graph, two people a physics tick. Measured here: 0.11 ms a tick on average for all 120, 3 ms at worst (a new route). A far trip is speeded up to at most 28 seconds, because a game hour lasts one minute.

**A day.** Doctor and nurse go to the hospital, bank clerk to the bank, teacher and student to school, shopkeeper opens the shop, farmer works the land and rests at noon, police report for duty and patrol. All get a lunch break, an errand or a friend's home in the evening, dinner and sleep. Offices and schools are closed on every seventh day. The phone app **People** shows anybody's day and the way to them.

**Together.** Households share a door. Friendship grows with every meeting and falls after a quarrel. News passes when people meet. The three best friends, the opinion of you and the last thing they know about you are saved.

**Buses.** Up to four lines a place, between a stand and a far stop, there and back along the shortest streets wide enough for a bus. Line names are invented.

**Not built.** Residents are not visible as themselves inside buildings: the staff figure carries the name of whoever is on duty. Nobody marries, grows old or changes job. Bus drivers and car drivers are not residents. Patrols answer what you do and pickpockets, not other people's quarrels.

**Trades.** `game/systems/ai/work.gd` holds a work routine for each of 24 street trades: the sweeper sweeps from stretch to stretch, the postman goes from door to door, the electrician looks at the poles, traffic police stand at a junction and wave, the water supplier, milk seller and newspaper boy make their rounds early, fishers stand in the surf. A routine only says where to go next, what to do there, for how long and what to say. Brain, day plan and body are the same for everybody.

**Favours.** Now and then somebody on the street asks you for help (`game/systems/tasks.gd`). They remember it and tell others.

**Typed talk.** `game/systems/ai/reply.gd` answers from who the person is, what they remember and how they like you. If Ollama runs on the same PC, a local model may word the answer. Nothing goes to the internet.

**Friends.** Somebody who likes you can become a friend and give a number. They call and write now and then (`game/ui/phone.gd`). Contacts and memories are saved.

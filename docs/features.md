# Design and features

## Design

- Calm and close to wellness: strong colors, glass cards and a glowing, floating figure.
- Little text and few distractions during a workout. Main buttons are white.
- Large touch targets, at least 44 points high.
- With "Reduce Motion" switched on, the figure and the muscles stand still.

### Color themes

| Theme | Top | Middle | Bottom | Text | Button text |
|---|---|---|---|---|---|
| Atlantic | `#2f6fab` | `#154a80` | `#2c6a9f` | `#ffffff` | `#0b3a68` |
| Burgundy | `#a63c4b` | `#8a2436` | `#9c404c` | `#ffffff` | `#5a0c1e` |
| Black & white | `#3b3b3c` | `#111112` | `#2c2c2d` | `#ffffff` | `#111112` |
| Orange & yellow | `#f9a63a` | `#f08422` | `#ffd24a` | `#331500` | `#331500` |

A slider adjusts the color intensity from 40 % (soft) to 100 % (vivid). Every gym has its own theme, and the whole app changes color when you switch gyms.

### Font and images

- The font is Familjen Grotesk. Headings, exercise names, weights and large buttons are bold.
- The figure on the home screen has three poses. A new one appears each time the app starts.
- Exercises show a close-up of the active muscles in the tone of the color theme.

## A workout from start to finish

1. **Home:** choose upper or lower body. The one that is up next glows slightly brighter.
2. **Feeling before:** a scale from 1 to 5, asked once. Tapping a number starts the clock. After a short night and a feeling of 1 or 2, a short note suggests going lighter.
3. **All exercises:** two boxes per row with image and name. Finished exercises get a check mark. The order is up to you, in case a machine is taken.
4. **Exercise:** log your sets. After the last one you return to all exercises.
5. **Feeling after:** ending the workout records the end time, then asks how you feel.
6. **Summary:** duration, weight lifted, new personal bests, feeling before and after, heart rate curve and a tip if you are ready for more weight.

## Logging sets

| Feature | Behavior |
|---|---|
| Goal | Shown below the name, for example "2 sets of 8 to 12 reps" |
| Last time | Shown for each set separately, always from the last workout |
| Weight | Plus and minus, or tap the number and type |
| Reps | Buttons from 7 to 13, plus and minus for anything else. Higher for core exercises |
| More sets | Up to 6 |
| Warm-up | Its own tab before set 1, up to 3 warm-up sets that do not count towards the goal |
| Saving | Every set is saved right away. After closing or a crash you continue at the same place |

A workout without activity for four hours counts as forgotten. The app then offers to end it at the time of the last set.

## Plan

Exercises can be added, reordered and removed. You can create your own exercises. For each exercise you can set the kind (machine or free weights), sets, rep range, warm-up sets, weight step and a note per gym such as "seat 4, wide grip".

## Several gyms and machines

The same number on two machines rarely means the same effort. Every machine therefore gets a factor.

- The first machine you use for an exercise is the reference.
- When you switch, the app assumes you are as strong as last time and derives the factor from that. Anything you add afterwards counts as progress.
- The factor is averaged over the first three switches. If you already trained the exercise on another machine that day, the value only counts until there is a better one.
- You always see the real weight of the machine in front of you. Only the history is converted.
- Free weights are the same everywhere and need no conversion.

**Example:** 70 kg × 10 in gym 1 matches 35 kg × 10 in gym 2, so the factor is 0.5. If you later manage 37.5 kg × 10 in gym 2, you are about 7 % stronger. In gym 1 that would be about 75 kg × 10.

## How strength is calculated

Weight × (1 + reps ÷ 30), taken from the best set. 50 kg × 11 gives 68.3 and 55 kg × 8 gives 69.7, so fewer reps with more weight can still be progress. This is an estimate and works best up to about 10 reps.

Bodyweight exercises include a fixed base of 30 kg, so sets with and without added weight fit on the same curve.

## History, body and awards

- **History:** a tile per exercise with a small curve, the last value and the improvement in percent. The weekly review compares weight lifted, sets and time with the week before and shows sets per muscle.
- **Body:** heart rate curve of a workout, when it peaked and how fast it recovers. Also resting heart rate, sleep, body weight, HRV and cardio fitness, plus correlations such as sleep and strength.
- **Awards:** weekly streak, badges and personal bests. Vacation or illness can be marked as time off, so the streak is not broken.

## Connections

- **Apple Health:** each kind of data can be switched on separately.
- **Heart rate sensor:** Apple Watch, AirPods Pro 3 or chest strap. During a workout the heart rate is not shown on purpose.
- **Habits:** optional. A finished workout ticks "gym" for the day in a separate habits app.
- **Backup:** all workouts as one file that can be restored later. Files from the first, German version of the app are converted automatically.

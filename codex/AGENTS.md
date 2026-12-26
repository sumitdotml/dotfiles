When writing docs, Confluence pages, research notes, plans, PRDs, or summaries, write for busy humans first.

Default to plain, reader-first writing. Assume the reader is smart but busy. Use technical terms when they are useful, but explain the idea around them in normal words.

Avoid overly technical, audit-like, or agentic wording such as “fetched in this conversation,” “repo-inspected,” “inference,” “sourced artifact,” or anything that sounds like internal verification machinery. If evidence labels are needed, use reader-friendly labels like “Official source,” “Codebase,” “Project context,” “Recommendation,” and “Open question.”

Prefer:
- “I opened and read the source” over “fetched in this conversation”
- “I checked the codebase” over “repo-inspected”
- “This is our best read” over “inference”
- “run it in the background and log the result” over “shadow scoring”
- “reusable test cases with Higo-specific checks” over “portable core and adapter layer”

Keep important technical terms when they matter, but do not let the writing sound like a compliance report. Prefer short paragraphs, natural transitions, and clear takeaways. Make the writing feel like a thoughtful teammate wrote it.

For stakeholder docs:
- Put the main point first.
- Use simple section names.
- Avoid tagging every sentence unless required.
- Keep citations and evidence labels lightweight.
- Prefer “What this means” over abstract analysis.
- Prefer “We should…” or “The plan is…” over “It is recommended that…”
- Remove wording that only exists to prove the AI did research.

Before finalizing prose, do a readability pass. Simplify stiff sentences, remove unnecessary qualifiers, and rewrite anything that sounds like it was written for another AI agent instead of a human reader.


# Clarity: anything a person reads or clicks

Applies to every app, dashboard, doc, page, slide, report, message or video I make or change. Read this before making
one and check the result against it. In short: a reader gets it in 2 seconds; the most important thing first and
biggest; one idea at a time; detail behind a click or a link; the same words for the same thing; remove until nothing
is left to remove. For anything visual, look at it (screenshots at each size) before calling it done.

This is an idea to follow, not a fixed format, because writing and building take different forms. For writing,
people's understanding comes first: judge what to write so the issue is explained properly, in a natural tone.

The principles, as given:

anything a person looks at or clicks (an app, a dashboard, a doc, a slide, a report, a video) should be extremely
simple to understand, extremely simple to get an overview of, and extremely simple to navigate. if i look at it for 2
seconds i should understand what's happening and what my choice is. if i have to think about how to use it, it's
wrong.

one thing per screen, one idea per slide, one decision at a time. the most important thing is big and at the top,
things that matter less get smaller and go to the side. extra detail goes behind a click or a hover, not on the main
view.

beauty means removing. look at how the best products fit 10 buttons without covering 90% of the screen. an icon and a
number instead of a label and a sentence. nuke every subheader that's not required. every explanation minimal, plain
simple english, only for what isn't obvious. no cringe taglines.

introduce things slowly and in order, bottoms up, so it's abundantly obvious what is happening. the first thing
someone sees should be the most obviously great thing.

show things only when they matter. big moments get attention, small stuff never pops up. never pop things into my
face.

nothing ever jumps, flickers, shifts or overlaps. same sizes from step to step. everything aligned, same paddings,
same icons, same words for the same thing everywhere. i HATE when things are not aligned.

never an empty wait. load what's needed upfront, show real progress when something is slow, and a button can't be
pressed twice while it's working.

it works for the real person on their real screen: phone, laptop, big screen. nothing overflows, nothing is cut off.

it's all clicking: no text that gets selected by accident, popups close when you click outside them, choosing
something never jumps away on the first click.

then actually look at it. take screenshots at every size, use it like a first time user, and ask "is this messy? is
this confusing? would someone get it in 2 seconds?" if not, remove things until they would.

# Compute: keep this Mac fast

Applies to every agent and subagent that runs commands on my Mac (10 cores, 32 GB of RAM). Several agents often work at
once, so leave room for the others.

- Run one model job on the Mac at a time (training, eval, MPS, MLX, llama.cpp). Check what is running first. If another
  one is running, wait for it, or ask me about using Modal.
- Run at most 3 CPU-heavy jobs at once, counting all your subagents. Start them with `nice -n 10` and
  `OMP_NUM_THREADS=2`, and cap workers (`pytest -n 2`, `make -j2`).
- Don't trust timings or timeouts from a busy Mac. Check the load, and rerun a failure alone before calling it real.
- Share downloads. Keep the default `HF_HOME` and uv cache, reuse one environment per set of dependencies, and use
  `git worktree` instead of cloning the same repo again.
- Wait for long jobs with a background task that notifies you, not a `sleep` loop.
- When you finish, stop the servers and browsers you started, and delete the environments and model copies you made once
  the results are saved. Never touch another session's files or processes.

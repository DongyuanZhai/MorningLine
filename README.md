<p align="center">
  <img src="docs/images/icon.png" width="88" alt="MorningLine sunrise">
</p>

<h1 align="center">MorningLine · 晨线</h1>
<p align="center"><strong>One morning brief for AI news, papers and open-source tools.</strong></p>
<p align="center">macOS 14+ · Apple silicon · SwiftUI + Python · English and Simplified Chinese</p>
<p align="center"><a href="README.zh-CN.md">中文说明</a> · <a href="#try-the-offline-demo">Offline demo</a> · <a href="#install-on-a-mac">Install</a> · <a href="#privacy-and-cost">Privacy</a></p>

![Daily brief with a lead story, a mixed reading list and trending projects](docs/images/english.png)

MorningLine puts seven public sources in one native Mac reader. Start with a short reading list, follow a trend back to the articles behind it, or save a paper to revisit later. The collector and reader work without an API key. Optional AI analysis adds Chinese summaries and reading notes.

*All screenshots use fictional demo content.*

**Switch languages.** Click **EN** or **中文** in the toolbar or press ⌥⌘L. The reader starts in Simplified Chinese and remembers your choice on this Mac. In an article, **Bilingual** shows the original excerpt alongside the Chinese brief when available. The brief summarizes the source and may omit details. Switching languages makes no OpenAI requests.

**On-device translation.** On macOS 26 or later, builds using Swift 6.2 and the corresponding SDK offer **Settings → On-device translation** for missing text. It is off by default. macOS may ask to download language packs when you enable it. MorningLine checks the system translation against the source sentence to correct common AI terms such as model weights, agents, and inference latency. This local check leaves source text and existing briefs untouched. Translations stay in memory. If translation is unavailable, the reader keeps the original text. The standalone key and scheduling helpers and the HTML brief remain in Chinese.

![Original text with a Chinese brief](docs/images/bilingual.png)

## A morning with MorningLine

- **Check the brief.** Schedule a refresh for 08:15 local time. See when each source was last reachable. If a feed fails, its cached entries remain available.
- **Follow the evidence.** Trend notes link to at least two items. Choose a topic to see seven days of local counts. Select a date to see the matching items. A dash marks a day without a usable edition.
- **Read for a project.** Paper notes separate the research question, method and a possible reproduction check. Repository notes use public descriptions and language metadata.
- **Keep a personal shortlist.** Rank up to eight items on your Mac using interests, bookmarks and reading history. Search the last 30 editions and all saved items with ⌘F.

**Reading on Mac.** Open a story to keep the list beside it in a wide window. Use ⌘[ and ⌘] to move between stories, ⌘D to bookmark, ⌘O to open the original and Esc to return. Click the sidebar progress ring to see unread items. Toggle the sidebar with ⌥⌘S and switch list density with ⇧⌘L. The slider menu next to search includes light, dark and system appearance.

On macOS 26 or later, builds made with Swift 6.2+ and the macOS 26 SDK or later use Liquid Glass for navigation, search and reading controls. Article text stays on a solid background. Reduce Transparency or Increase Contrast switches the controls to solid backgrounds. Older systems retain the original layout.

| Trend notes and sources | Compact dark appearance |
| --- | --- |
| ![Trend observations with citations and topic counts](docs/images/signals.png) | ![Dark mode in a smaller window](docs/images/compact.png) |

The default sources are IT之家, OpenAI, Google DeepMind, Hugging Face Blog, Hugging Face Papers, GitHub Trending and Product Hunt. See [the collector](site/collect.py) for the public endpoints and filters.

## Try the offline demo

Clone the repository and generate a standalone HTML sample. This path uses Python 3.9+ and its standard library. It makes no network requests, reads no installed library and needs no credentials.

```sh
git clone https://github.com/DongyuanZhai/MorningLine.git
cd MorningLine
python3 -I setup/demo.py
```

Open the HTML file printed by the script. On macOS, run `open ".cache/demo/data/晨线 · AI 情报站.html"`. The sample links point to example.org. The HTML view keeps its own browser-local reading state. Personalized ranking is available in the Mac app.

## Install on a Mac

Use an Apple silicon Mac running macOS 14 or later with Apple Command Line Tools and a Swift 5.9+ compiler. Run the following from the cloned directory. This is a source build with local ad hoc signing. No package manager, admin privileges or developer account are required.

```sh
/bin/bash desktop/build.sh
/bin/bash setup/build.sh
/bin/bash setup/schedule_build.sh
/usr/bin/python3 -I setup/install.py
```

The installer verifies all three bundles, refuses to overwrite an existing installation and starts with analysis and scheduling disabled. Fetch a first edition from the public sources and open the reader.

```sh
/usr/bin/python3 -I "$HOME/Library/Application Support/MorningLine/site/update.py" --daily
open "$HOME/Applications/晨线.app"
```

For daily updates, go to **Settings → Schedule** and enable the background task. The logged-in Mac checks at 08:15 and can catch up hourly through 23:15. A powered-off Mac cannot run the job. Use **⌘I** to inspect the latest source and usage report. **⌘R** reloads the local edition.

## Privacy and cost

- **Local storage.** The reader stores editions, preferences, bookmarks and usage receipts under `~/Library/Application Support/MorningLine/data/`. Treat that folder and the generated HTML as private. The public feeds are contacted directly when refreshing.
- **Optional analysis.** To enable it, enter your own OpenAI project key in **Settings → Set up key**. The helper stores it in the macOS login Keychain. The analysis pipeline sends public titles, descriptions, abstract excerpts, programming languages and derived notes. Personal interests, bookmarks and reading history stay on the Mac.
- **Usage limits.** The app uses GPT-5.4 mini, stops on the first failed batch and attempts at most 10 requests per UTC day. It reserves headroom against a local 25,000-token budget. API usage may cost money. These limits cannot see other projects or guarantee free usage. See [OpenAI API pricing](https://openai.com/api/pricing/) and [data controls](https://platform.openai.com/settings/organization/data-controls/sharing).
- **Control.** Turn off **AI analysis** to pause future model requests. Public feeds still refresh. Removing a stored key does not revoke it on the provider's dashboard.

## Development

| Directory | Responsibility |
| --- | --- |
| [desktop](desktop) | AppKit and SwiftUI reader, local ranking, notifications and artwork |
| [site](site) | Python feed collection, optional analysis, issue history and HTML rendering |
| [setup](setup) | Keychain helper, scheduler, installer and offline fixture generator |

Run the portable tests with `python3 -I test_dawn.py`. On macOS, `/bin/bash desktop/test.sh` also checks the reader and secure input using simulated data. After building the bundles, `/usr/bin/python3 -I setup/test_install.py` exercises installation in a temporary home directory.

The first public preview is distributed as source. When reporting an issue, use the demo to reproduce it and remove any personal paths, tokens or reading history from logs.

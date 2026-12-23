--[[
	Closes the issues a release fixes once that release is published.

	Usage: lute run close-released-issues [--tag <tag>] [--dry-run]

	A pull request whose body says "Closes #123" links issue #123. This repo
	turns off GitHub's "Auto-close issues with merged linked pull requests"
	setting, so a linked issue stays open after its pull request merges, and
	its Development sidebar shows the merged fix. Changewrite runs this as its
	post-publish hook. It finds the pull requests merged since the previous
	published release and closes the issues they link in this repository, with
	a comment naming the release. It finds those pull requests from squash-merge
	commit subjects, which end in the number, such as "Add a thing (#42)".

	--tag names the release, and defaults to CHANGEWRITE_TAG, which Changewrite
	sets for its hooks. --dry-run prints what would be closed and changes
	nothing. The repository comes from GITHUB_REPOSITORY, or from `gh` outside
	CI. `gh` needs a token that can write issues. Changewrite runs its hooks
	with GH_TOKEN set to its `github-token` input, which release.yml fills with
	the flipbook-backend app's token.

	The release is already published when this runs, and a failing hook would
	skip the steps after it in release.yml, such as unlocking the publish pull
	request. So a problem here shows up as a warning in the run instead of a
	failure.
]]
local cli = require("@lpm/batteries@v1.0.1-nightly.20261115/cli")
local process = require("@std/process")

local parseLinkedIssues = require("@scripts/lib/releases/parseLinkedIssues")
local parsePullRequestNumbers = require("@scripts/lib/releases/parsePullRequestNumbers")
local readPublishedReleases = require("@scripts/lib/releases/readPublishedReleases")

-- GitHub Actions shows a line in this form as a warning on the run.
local function warn(message: string)
	print(`::warning::{message}`)
end

local function gh(args: { string }): string
	local command = { "gh" }
	table.move(args, 1, #args, 2, command)
	local result = process.run(command)
	assert(result.ok, `gh {args[1]} {args[2] or ""} failed: {result.stderr}`)
	return result.stdout
end

local function readRepo(): string
	local repo = process.env.GITHUB_REPOSITORY
	if repo and repo ~= "" then
		return repo
	end
	local output = gh({
		"repo",
		"view",
		"--json",
		"nameWithOwner",
		"-q",
		".nameWithOwner",
	})
	local trimmed = output:gsub("%s+$", "")
	return trimmed
end

-- The tag of the published release just before `tag`, or nil when `tag` is the
-- first one.
local function findPreviousTag(repo: string, tag: string): string?
	local releases = readPublishedReleases(repo)
	for index, release in releases do
		if release.tag == tag then
			return if index > 1 then releases[index - 1].tag else nil
		end
	end
	error(`{tag} is not a published release of {repo}`)
end

local function readCommitSubjects(repo: string, from: string, to: string): string
	return gh({
		"api",
		"--paginate",
		`repos/{repo}/compare/{from}...{to}`,
		"--jq",
		'.commits[].commit.message | split("\\n")[0]',
	})
end

-- One query asks for every pull request's links at once. Each pull request
-- gets an alias, such as pr42, since a query can't repeat a field name.
local function readLinks(repo: string, prs: { number }): string
	local owner, name = repo:match("^([^/]+)/(.+)$")
	assert(owner and name, `Expected owner/name, got {repo}`)

	local fields: { string } = {}
	for _, pr in prs do
		table.insert(
			fields,
			`pr{pr}: pullRequest(number: {pr}) \{ closingIssuesReferences(first: 50) \{ nodes \{ number state repository \{ nameWithOwner } } } }`
		)
	end
	local query = `query($owner: String!, $name: String!) \{ repository(owner: $owner, name: $name) \{ {table.concat(
		fields,
		" "
	)} } }`

	return gh({
		"api",
		"graphql",
		"-f",
		`query={query}`,
		"-f",
		`owner={owner}`,
		"-f",
		`name={name}`,
		"--jq",
		'.data.repository | to_entries[] | (.key | ltrimstr("pr")) as $pr | .value.closingIssuesReferences.nodes[]? | "\\($pr) \\(.number) \\(.state) \\(.repository.nameWithOwner)"',
	})
end

local function closeReleasedIssues(tag: string?, dryRun: boolean)
	assert(tag, "Pass --tag, or set CHANGEWRITE_TAG")
	local repo = readRepo()
	local previous = findPreviousTag(repo, tag)
	if previous == nil then
		print(`{tag} is the first release, so there's nothing to compare it with`)
		return
	end

	local prs = parsePullRequestNumbers(readCommitSubjects(repo, previous, tag))
	print(`{tag} has {#prs} pull requests since {previous}`)
	if #prs == 0 then
		return
	end

	local linked = parseLinkedIssues(readLinks(repo, prs), repo)

	-- Someone may have closed one of these by hand. When several are closed,
	-- though, GitHub most likely closed them at merge, because the auto-close
	-- setting is back on.
	for _, issue in linked.closed do
		warn(
			`#{issue.number}, linked from #{issue.pr}, was already closed. Check that "Auto-close issues with merged linked pull requests" is still off.`
		)
	end

	local comment = `Released in [{tag}](https://github.com/{repo}/releases/tag/{tag}).`
	for _, issue in linked.open do
		if dryRun then
			print(`Would close #{issue.number}, linked from #{issue.pr}`)
			continue
		end
		local result = process.run({
			"gh",
			"issue",
			"close",
			tostring(issue.number),
			"--repo",
			repo,
			"--reason",
			"completed",
			"--comment",
			comment,
		})
		if result.ok then
			print(`Closed #{issue.number}, linked from #{issue.pr}`)
		else
			warn(`Could not close #{issue.number}: {result.stderr}`)
		end
	end
end

local args = cli.parser()
args:add("script", "positional", {
	help = "Path to the script being run. Provided automatically by Lute",
})
args:add("tag", "option", { help = "The published release, such as v2.8.0. Defaults to CHANGEWRITE_TAG" })
args:add("dry-run", "flag", { help = "Print what would be closed without closing anything" })
args:parse({ ... })

local tag = args:get("tag") or process.env.CHANGEWRITE_TAG
if tag == "" then
	tag = nil
end
local ok, err = pcall(closeReleasedIssues, tag, args:has("dry-run"))
if not ok then
	warn(`Could not close the issues {tag or "this release"} fixes: {err}`)
end

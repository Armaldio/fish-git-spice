package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"os/exec"
	"strings"
	"time"
)

// DownStack represents the base branch details in the stack.
type DownStack struct {
	Name         string `json:"name"`
	NeedsRestack bool   `json:"needsRestack"`
}

// UpStack represents a branch directly above in the stack.
type UpStack struct {
	Name string `json:"name"`
}

// Commit represents a Git commit detail.
type Commit struct {
	Sha     string `json:"sha"`
	Subject string `json:"subject"`
}

// Comments contains information about PR/MR comment resolution.
type Comments struct {
	Resolved   int `json:"resolved"`
	Unresolved int `json:"unresolved"`
	Total      int `json:"total"`
}

// ChangeRequest contains human-readable CR details.
type ChangeRequest struct {
	Id       string    `json:"id"`
	Url      string    `json:"url"`
	Status   string    `json:"status"`
	Comments *Comments `json:"comments"`
}

// PushStatus contains upstream synchronization details.
type PushStatus struct {
	Ahead     int  `json:"ahead"`
	Behind    int  `json:"behind"`
	NeedsPush bool `json:"needsPush"`
}

// Branch represents a single tracked branch outputted from gs log --json.
type Branch struct {
	Name     string         `json:"name"`
	Current  bool           `json:"current"`
	Worktree string         `json:"worktree"`
	Down     *DownStack     `json:"down"`
	Ups      []UpStack      `json:"ups"`
	Commits  []Commit       `json:"commits"`
	Change   *ChangeRequest `json:"change"`
	Push     *PushStatus    `json:"push"`
}

// Metrics represents calculated git-spice status details for the current branch.
type Metrics struct {
	InRepository         bool   `json:"in_repository"`
	Tracked              bool   `json:"tracked"`
	BranchName           string `json:"branch_name"`
	Level                int    `json:"level"`
	Total                int    `json:"total"`
	CurrentNeedsRestack  bool   `json:"current_needs_restack"`
	StackNeedsRestack    bool   `json:"stack_needs_restack"`
	NeedsPush            bool   `json:"needs_push"`
	Ahead                int    `json:"ahead"`
	Behind               int    `json:"behind"`
	PRNumber             string `json:"pr_number"`
	PRStatus             string `json:"pr_status"`
	PRUnresolvedComments int    `json:"pr_unresolved_comments"`
}

func main() {
	formatFlag := flag.String("format", "🌶️ [%l/%t]%R%P%C", "Format template string for text output")
	jsonFlag := flag.Bool("json", false, "Output raw computed status as a JSON object")
	crStatus := flag.Bool("cr-status", false, "Fetch Change Request status (can trigger remote calls)")
	crComments := flag.Bool("cr-comments", false, "Fetch Change Request comment details (can trigger remote calls)")
	timeoutMs := flag.Int("timeout", 200, "Timeout in milliseconds for git-spice execution")

	flag.Parse()

	// Locate and build the command to execute
	cmdName, baseArgs := findGitSpiceCmd()
	if cmdName == "" {
		// git-spice is not installed. Exit silently.
		return
	}

	// Prepare arguments with flags to optimize performance
	args := append(baseArgs, fmt.Sprintf("--cr-status=%t", *crStatus), fmt.Sprintf("--cr-comments=%t", *crComments))

	// Run command with strict timeout to prevent prompt blocking
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(*timeoutMs)*time.Millisecond)
	defer cancel()

	cmd := exec.CommandContext(ctx, cmdName, args...)
	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr

	err := cmd.Run()
	if err != nil {
		// Not inside a git repository, or command failed. Exit silently.
		return
	}

	// Parse JSON objects, one per line
	branches, err := parseJSONLines(&stdout)
	if err != nil || len(branches) == 0 {
		// Error parsing or empty output (e.g. no tracked branches). Exit silently.
		return
	}

	metrics := computeMetrics(branches)
	if !metrics.Tracked {
		// On a non-tracked branch or trunk. Exit silently unless explicitly requested.
		return
	}

	if *jsonFlag {
		outputJSON(metrics)
	} else {
		fmt.Print(formatOutput(*formatFlag, metrics))
	}
}

// findGitSpiceCmd tries to locate 'git-spice' or 'git spice' and returns command and base arguments.
func findGitSpiceCmd() (string, []string) {
	if _, err := exec.LookPath("git-spice"); err == nil {
		return "git-spice", []string{"log", "short", "--json"}
	}
	if _, err := exec.LookPath("git"); err == nil {
		// Check if 'git spice' subcommand is valid
		checkCmd := exec.Command("git", "spice", "--version")
		if err := checkCmd.Run(); err == nil {
			return "git", []string{"spice", "log", "short", "--json"}
		}
	}
	return "", nil
}

// parseJSONLines parses stream of JSON lines into a slice of Branch.
func parseJSONLines(r io.Reader) ([]Branch, error) {
	var branches []Branch
	scanner := bufio.NewScanner(r)
	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())
		if line == "" {
			continue
		}
		var b Branch
		if err := json.Unmarshal([]byte(line), &b); err == nil {
			branches = append(branches, b)
		}
	}
	return branches, scanner.Err()
}

// computeMetrics aggregates branch details into high-level metrics.
func computeMetrics(branches []Branch) *Metrics {
	var currentBranch *Branch
	branchesMap := make(map[string]*Branch)
	for i := range branches {
		b := &branches[i]
		branchesMap[b.Name] = b
		if b.Current {
			currentBranch = b
		}
	}

	if currentBranch == nil || currentBranch.Down == nil {
		return &Metrics{
			InRepository: true,
			Tracked:      false,
		}
	}

	metrics := &Metrics{
		InRepository: true,
		Tracked:      true,
		BranchName:   currentBranch.Name,
	}

	// Calculate current stack level
	level := 1
	curr := currentBranch
	for curr.Down != nil {
		downBranch, exists := branchesMap[curr.Down.Name]
		if !exists || downBranch.Down == nil {
			// Down branch is trunk/untracked, terminate path traversal
			break
		}
		level++
		curr = downBranch
	}
	metrics.Level = level

	// Calculate upstack height to get the total stack height
	maxUpHeight := findMaxUpHeight(currentBranch.Name, branchesMap)
	metrics.Total = level + maxUpHeight

	// Restack status
	if currentBranch.Down != nil && currentBranch.Down.NeedsRestack {
		metrics.CurrentNeedsRestack = true
	}
	metrics.StackNeedsRestack = hasStackNeedsRestack(currentBranch.Name, branchesMap)

	// Push status
	if currentBranch.Push != nil {
		metrics.NeedsPush = currentBranch.Push.NeedsPush
		metrics.Ahead = currentBranch.Push.Ahead
		metrics.Behind = currentBranch.Push.Behind
	}

	// Change request details
	if currentBranch.Change != nil {
		metrics.PRNumber = currentBranch.Change.Id
		metrics.PRStatus = currentBranch.Change.Status
		if currentBranch.Change.Comments != nil {
			metrics.PRUnresolvedComments = currentBranch.Change.Comments.Unresolved
		}
	}

	return metrics
}

// findMaxUpHeight recursively calculates the maximum height of the stack branches above the current branch.
func findMaxUpHeight(name string, m map[string]*Branch) int {
	b, exists := m[name]
	if !exists || len(b.Ups) == 0 {
		return 0
	}
	maxHeight := 0
	for _, up := range b.Ups {
		h := 1 + findMaxUpHeight(up.Name, m)
		if h > maxHeight {
			maxHeight = h
		}
	}
	return maxHeight
}

// hasStackNeedsRestack checks if any branch in the entire connected stack requires restacking.
func hasStackNeedsRestack(name string, m map[string]*Branch) bool {
	bottom := m[name]
	if bottom == nil {
		return false
	}
	// Trace down to bottommost branch in the stack
	for bottom.Down != nil {
		downBranch, exists := m[bottom.Down.Name]
		if !exists {
			break
		}
		bottom = downBranch
	}

	visited := make(map[string]bool)
	return checkNeedsRestackUp(bottom.Name, m, visited)
}

// checkNeedsRestackUp traverses up from the bottom branch checking needsRestack status.
func checkNeedsRestackUp(name string, m map[string]*Branch, visited map[string]bool) bool {
	if visited[name] {
		return false
	}
	visited[name] = true

	b, exists := m[name]
	if !exists {
		return false
	}

	if b.Down != nil && b.Down.NeedsRestack {
		return true
	}

	for _, up := range b.Ups {
		if checkNeedsRestackUp(up.Name, m, visited) {
			return true
		}
	}
	return false
}

// formatOutput formats status output according to custom template string.
func formatOutput(format string, m *Metrics) string {
	res := format
	res = strings.ReplaceAll(res, "%l", fmt.Sprintf("%d", m.Level))
	res = strings.ReplaceAll(res, "%t", fmt.Sprintf("%d", m.Total))
	res = strings.ReplaceAll(res, "%b", m.BranchName)

	// Restack (stack-wide)
	if m.StackNeedsRestack {
		res = strings.ReplaceAll(res, "%R", " 🔄")
	} else {
		res = strings.ReplaceAll(res, "%R", "")
	}

	// Restack (current branch only)
	if m.CurrentNeedsRestack {
		res = strings.ReplaceAll(res, "%r", " 🔄")
	} else {
		res = strings.ReplaceAll(res, "%r", "")
	}

	// Push status
	if m.NeedsPush {
		res = strings.ReplaceAll(res, "%P", " ⬆️")
	} else {
		res = strings.ReplaceAll(res, "%P", "")
	}

	// PR Number
	res = strings.ReplaceAll(res, "%p", m.PRNumber)

	// PR Status
	statusIndicator := ""
	switch m.PRStatus {
	case "open":
		statusIndicator = "🟢"
	case "merged":
		statusIndicator = "🟣"
	case "closed":
		statusIndicator = "🔴"
	}
	res = strings.ReplaceAll(res, "%s", statusIndicator)

	// PR Unresolved Comments
	commentStr := ""
	if m.PRUnresolvedComments > 0 {
		commentStr = fmt.Sprintf(" 💬%d", m.PRUnresolvedComments)
	}
	res = strings.ReplaceAll(res, "%C", commentStr)

	return res
}

// outputJSON prints metrics as JSON.
func outputJSON(m *Metrics) {
	encoder := json.NewEncoder(os.Stdout)
	_ = encoder.Encode(m)
}

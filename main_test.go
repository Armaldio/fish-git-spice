package main

import (
	"strings"
	"testing"
)

func TestParseJSONLines(t *testing.T) {
	input := `{"name":"feature-a","current":true,"down":{"name":"main","needsRestack":false}}
{"name":"feature-b","ups":[{"name":"feature-c"}]}`

	reader := strings.NewReader(input)
	branches, err := parseJSONLines(reader)
	if err != nil {
		t.Fatalf("Unexpected error: %v", err)
	}

	if len(branches) != 2 {
		t.Fatalf("Expected 2 branches, got %d", len(branches))
	}

	if branches[0].Name != "feature-a" || !branches[0].Current {
		t.Errorf("Unexpected branch 0: %+v", branches[0])
	}

	if branches[1].Name != "feature-b" || len(branches[1].Ups) != 1 || branches[1].Ups[0].Name != "feature-c" {
		t.Errorf("Unexpected branch 1: %+v", branches[1])
	}
}

func TestComputeMetricsLinear(t *testing.T) {
	// Stack: main -> feature-a -> feature-b (current) -> feature-c
	branches := []Branch{
		{
			Name: "feature-a",
			Down: &DownStack{Name: "main", NeedsRestack: false},
			Ups:  []UpStack{{Name: "feature-b"}},
		},
		{
			Name:    "feature-b",
			Current: true,
			Down:    &DownStack{Name: "feature-a", NeedsRestack: false},
			Ups:     []UpStack{{Name: "feature-c"}},
			Push:    &PushStatus{Ahead: 1, Behind: 0, NeedsPush: true},
			Change: &ChangeRequest{
				Id:     "#10",
				Status: "open",
				Comments: &Comments{
					Resolved:   1,
					Unresolved: 3,
					Total:      4,
				},
			},
		},
		{
			Name: "feature-c",
			Down: &DownStack{Name: "feature-b", NeedsRestack: false},
		},
	}

	metrics := computeMetrics(branches)

	if !metrics.Tracked {
		t.Fatal("Expected current branch to be tracked")
	}

	if metrics.BranchName != "feature-b" {
		t.Errorf("Expected branch name feature-b, got %s", metrics.BranchName)
	}

	// Level of feature-b (above main, feature-a) -> 2
	if metrics.Level != 2 {
		t.Errorf("Expected level 2, got %d", metrics.Level)
	}

	// Total height: level (2) + upstack (1 for feature-c) = 3
	if metrics.Total != 3 {
		t.Errorf("Expected total stack size 3, got %d", metrics.Total)
	}

	if metrics.CurrentNeedsRestack {
		t.Error("Expected current branch to not need restack")
	}

	if metrics.StackNeedsRestack {
		t.Error("Expected stack to not need restack")
	}

	if !metrics.NeedsPush || metrics.Ahead != 1 || metrics.Behind != 0 {
		t.Errorf("Unexpected push status: %+v", metrics)
	}

	if metrics.PRNumber != "#10" || metrics.PRStatus != "open" || metrics.PRUnresolvedComments != 3 {
		t.Errorf("Unexpected PR change status: %+v", metrics)
	}
}

func TestComputeMetricsRestack(t *testing.T) {
	// Stack: main -> feature-a -> feature-b (current, needs restack) -> feature-c
	branches := []Branch{
		{
			Name: "feature-a",
			Down: &DownStack{Name: "main", NeedsRestack: false},
			Ups:  []UpStack{{Name: "feature-b"}},
		},
		{
			Name:    "feature-b",
			Current: true,
			Down:    &DownStack{Name: "feature-a", NeedsRestack: true}, // Needs restack!
			Ups:     []UpStack{{Name: "feature-c"}},
		},
		{
			Name: "feature-c",
			Down: &DownStack{Name: "feature-b", NeedsRestack: false},
		},
	}

	metrics := computeMetrics(branches)

	if !metrics.CurrentNeedsRestack {
		t.Error("Expected current branch to need restack")
	}

	if !metrics.StackNeedsRestack {
		t.Error("Expected stack to need restack")
	}
}

func TestComputeMetricsBranched(t *testing.T) {
	// Branched upstack:
	//           -> feature-c
	// feature-b
	//           -> feature-d -> feature-e
	branches := []Branch{
		{
			Name:    "feature-b",
			Current: true,
			Down:    &DownStack{Name: "main", NeedsRestack: false},
			Ups:     []UpStack{{Name: "feature-c"}, {Name: "feature-d"}},
		},
		{
			Name: "feature-c",
			Down: &DownStack{Name: "feature-b", NeedsRestack: false},
		},
		{
			Name: "feature-d",
			Down: &DownStack{Name: "feature-b", NeedsRestack: false},
			Ups:  []UpStack{{Name: "feature-e"}},
		},
		{
			Name: "feature-e",
			Down: &DownStack{Name: "feature-d", NeedsRestack: false},
		},
	}

	metrics := computeMetrics(branches)

	// Level: 1 (feature-b is directly above trunk)
	if metrics.Level != 1 {
		t.Errorf("Expected level 1, got %d", metrics.Level)
	}

	// Max up height is 2 (feature-d -> feature-e). So total height is 1 + 2 = 3.
	if metrics.Total != 3 {
		t.Errorf("Expected total stack size 3, got %d", metrics.Total)
	}
}

func TestFormatOutput(t *testing.T) {
	m := &Metrics{
		BranchName:           "my-branch",
		Level:                3,
		Total:                5,
		CurrentNeedsRestack:  true,
		StackNeedsRestack:    true,
		NeedsPush:            true,
		PRNumber:             "#105",
		PRStatus:             "open",
		PRUnresolvedComments: 2,
	}

	tests := []struct {
		format string
		expect string
	}{
		{"%b [%l/%t]", "my-branch [3/5]"},
		{"🌶️ [%l/%t]%R%P%C", "🌶️ [3/5] 🔄 ⬆️ 💬2"},
		{"%s (%p)", "🟢 (#105)"},
		{"%r", " 🔄"},
	}

	for _, tc := range tests {
		got := formatOutput(tc.format, m)
		if got != tc.expect {
			t.Errorf("For format %q: expected %q, got %q", tc.format, tc.expect, got)
		}
	}
}

func TestFormatOutputClean(t *testing.T) {
	m := &Metrics{
		BranchName:           "my-branch",
		Level:                1,
		Total:                1,
		CurrentNeedsRestack:  false,
		StackNeedsRestack:    false,
		NeedsPush:            false,
		PRNumber:             "",
		PRStatus:             "",
		PRUnresolvedComments: 0,
	}

	got := formatOutput("🌶️ [%l/%t]%R%P%C", m)
	expect := "🌶️ [1/1]"
	if got != expect {
		t.Errorf("Expected %q, got %q", expect, got)
	}
}

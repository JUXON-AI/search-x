package chromebrowser

import (
	"context"
	"testing"
	"time"
)

func TestNewRequiresProfileDirectory(t *testing.T) {
	t.Parallel()

	if _, err := New(Config{Timeout: time.Second}); err == nil {
		t.Fatal("New() error = nil, want profile directory validation error")
	}
}

func TestRetryAfterColdStartFailureUsesNewContext(t *testing.T) {
	client, err := New(Config{ProfileDir: t.TempDir(), ExecPath: "/bin/false", Timeout: time.Second})
	if err != nil {
		t.Fatal(err)
	}
	defer client.Close()
	failed := client.browserCtx
	if err := client.ensureBrowser(); err == nil {
		t.Fatal("expected browser startup failure")
	}
	if failed.Err() != context.Canceled || client.browserCtx == failed {
		t.Fatal("failed browser context was not retired")
	}
	client.browserInit = func(ctx context.Context) error { return ctx.Err() }
	if err := client.ensureBrowser(); err != nil {
		t.Fatalf("retry: %v", err)
	}
}

func TestCloseCancelsPendingColdStart(t *testing.T) {
	client, err := New(Config{ProfileDir: t.TempDir(), Timeout: time.Second})
	if err != nil {
		t.Fatal(err)
	}
	started := make(chan struct{})
	done := make(chan error, 1)
	client.browserInit = func(ctx context.Context) error {
		close(started)
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(3 * time.Second):
			return context.DeadlineExceeded
		}
	}
	go func() { done <- client.ensureBrowser() }()
	<-started
	client.Close()
	if err := <-done; err != context.Canceled {
		t.Fatalf("startup result on close: %v", err)
	}
	if err := client.ensureBrowser(); err != context.Canceled {
		t.Fatalf("unexpected retry after close: %v", err)
	}
}

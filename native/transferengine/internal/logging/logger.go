package logging

import (
	"io"
	"log/slog"
)

func New(writer io.Writer, level slog.Level) *slog.Logger {
	return slog.New(slog.NewTextHandler(writer, &slog.HandlerOptions{Level: level}))
}

func NewDiscard() *slog.Logger {
	return New(io.Discard, slog.LevelError)
}

package crypto

import (
	"bytes"
	"compress/gzip"
	"crypto/aes"
	"crypto/cipher"
	"crypto/pbkdf2"
	"crypto/rand"
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
)

const (
	SaltLength       = 16
	PBKDF2Iterations = 10000
	KeyLength        = 32
	MaxInflatedSize  = 16 << 20
)

func Compress(input []byte) ([]byte, error) {
	var output bytes.Buffer
	writer := gzip.NewWriter(&output)
	if _, err := writer.Write(input); err != nil {
		return nil, fmt.Errorf("compress payload: %w", err)
	}
	if err := writer.Close(); err != nil {
		return nil, fmt.Errorf("close compressed payload: %w", err)
	}
	return output.Bytes(), nil
}

func Decompress(input []byte) ([]byte, error) {
	reader, err := gzip.NewReader(bytes.NewReader(input))
	if err != nil {
		return nil, fmt.Errorf("open compressed payload: %w", err)
	}
	defer reader.Close()
	limited := io.LimitReader(reader, MaxInflatedSize+1)
	output, err := io.ReadAll(limited)
	if err != nil {
		return nil, fmt.Errorf("read compressed payload: %w", err)
	}
	if len(output) > MaxInflatedSize {
		return nil, errors.New("decompressed payload exceeds limit")
	}
	return output, nil
}

func Encrypt(compressed []byte, passphrase, transferID string) (ciphertext, salt, nonce, mac []byte, err error) {
	salt = make([]byte, SaltLength)
	if _, err = rand.Read(salt); err != nil {
		return nil, nil, nil, nil, fmt.Errorf("create salt: %w", err)
	}
	gcm, err := transferCipher(passphrase, salt)
	if err != nil {
		return nil, nil, nil, nil, err
	}
	nonce = make([]byte, gcm.NonceSize())
	if _, err = rand.Read(nonce); err != nil {
		return nil, nil, nil, nil, fmt.Errorf("create nonce: %w", err)
	}
	sealed := gcm.Seal(nil, nonce, compressed, []byte(fmt.Sprintf("regelmaessig.transfer:1:%s", transferID)))
	mac = append([]byte(nil), sealed[len(sealed)-gcm.Overhead():]...)
	return sealed[:len(sealed)-gcm.Overhead()], salt, nonce, mac, nil
}

func Decrypt(ciphertext, salt, nonce, mac []byte, passphrase, transferID string) ([]byte, error) {
	gcm, err := transferCipher(passphrase, salt)
	if err != nil {
		return nil, err
	}
	if len(salt) != SaltLength || len(nonce) != gcm.NonceSize() || len(mac) != gcm.Overhead() {
		return nil, errors.New("invalid encrypted transfer metadata")
	}
	sealed := append(append([]byte(nil), ciphertext...), mac...)
	clear, err := gcm.Open(nil, nonce, sealed, []byte(fmt.Sprintf("regelmaessig.transfer:1:%s", transferID)))
	if err != nil {
		return nil, errors.New("transfer authentication failed")
	}
	return clear, nil
}

func transferCipher(passphrase string, salt []byte) (cipher.AEAD, error) {
	key, err := pbkdf2.Key(sha256.New, passphrase, salt, PBKDF2Iterations, KeyLength)
	if err != nil {
		return nil, fmt.Errorf("derive transfer key: %w", err)
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, fmt.Errorf("create cipher: %w", err)
	}
	return cipher.NewGCM(block)
}

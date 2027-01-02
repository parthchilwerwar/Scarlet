# What the speech part is made of

`scarlet-voice`, the small program that turns speech into text, is Scarlet's own and under the MIT License like the rest of it. It isn't a part of
Scarlet's download: Scarlet fetches it, and the speech files, when the person switches speech on.

| Part | Where from | Licence |
|---|---|---|
| The recognition inside the program | [TinyASR](https://github.com/dkaraush/tinyasr), commit 82df8aaa266baacd80f54f80459028dd24e55b31, not changed | Apache License 2.0, [TinyASR-LICENSE.txt](TinyASR-LICENSE.txt) |
| The speech files (`.tzf`) | [TelegramMessenger/TinyASR](https://huggingface.co/TelegramMessenger/TinyASR) on Hugging Face, not changed | Apache License 2.0, the same text |
| The file that finds speech in sound (`silero_vad.onnx`) | [Silero VAD](https://github.com/snakers4/silero-vad), as TinyASR offers it, not changed | MIT, [SileroVAD-LICENSE.txt](SileroVAD-LICENSE.txt) |
| Rust's standard library inside the program | [Rust](https://github.com/rust-lang/rust), copyright The Rust Project contributors | Apache License 2.0 or MIT; taken under Apache 2.0, the same text as TinyASR's |
| The start of the Windows program, only if it was built on Linux with `voice/build.sh` | [mingw-w64](https://www.mingw-w64.org), copyright the mingw-w64 project | Zope Public License 2.1, below, and public domain |

TinyASR's authors say that their models were trained mostly on [YODAS v3](https://huggingface.co/datasets/espnet/yodas3) (ESPnet, CC BY 3.0), which is made of
YouTube sound under Creative Commons licences; the page of that collection names the sources.

## mingw-w64: Zope Public License 2.1

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

   1. Redistributions in source code must retain the accompanying
      copyright notice, this list of conditions, and the following
      disclaimer.
   2. Redistributions in binary form must reproduce the accompanying
      copyright notice, this list of conditions, and the following
      disclaimer in the documentation and/or other materials provided
      with the distribution.
   3. Names of the copyright holders must not be used to endorse or
      promote products derived from this software without prior
      written permission from the copyright holders.
   4. The right to distribute this software or to use it for any
      purpose does not give you the right to use Servicemarks (sm) or
      Trademarks (tm) of the copyright holders.  Use of them is
      covered by separate agreement with the copyright holders.
   5. If any files are modified, you must cause the modified files to
      carry prominent notices stating that you changed the files and
      the date of any change.

Disclaimer

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS ``AS IS'' AND ANY
EXPRESSED OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS BE
LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR
BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE
OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

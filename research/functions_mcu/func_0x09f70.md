# func_0x09f70

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080009f70) | `0x00009f70` |
| code size | 28 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x09f8c (bl, outside function list)
- 0x0a0a0 (bl, outside function list)
- 0x0a14c (bl, outside function list)
- 0x0a368 (bl, outside function list)
- 0x0a39c (bl, outside function list)
- 0x0a64c (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x09f64` (bl @0x00009f6a)


## Disassembly

```asm
  09f70:  push {lr}                         
  09f72:  bl #0xa39c                        -> 0x0a39c (outside function list)
  09f76:  bl #0xa0a0                        -> 0x0a0a0 (outside function list)
  09f7a:  bl #0xa14c                        -> 0x0a14c (outside function list)
  09f7e:  bl #0x9f8c                        -> 0x09f8c (outside function list)
  09f82:  bl #0xa368                        -> 0x0a368 (outside function list)
  09f86:  bl #0xa64c                        -> 0x0a64c (outside function list)
  09f8a:  pop {pc}                          
```

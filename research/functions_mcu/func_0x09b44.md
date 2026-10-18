# func_0x09b44

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080009b44) | `0x00009b44` |
| code size | 24 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x09b5c (bl, outside function list)
- 0x09c18 (bl, outside function list)
- 0x09c64 (bl, outside function list)
- 0x09db4 (bl, outside function list)
- 0x09ddc (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x09f64` (bl @0x00009f66)


## Disassembly

```asm
  09b44:  push {lr}                         
  09b46:  bl #0x9ddc                        -> 0x09ddc (outside function list)
  09b4a:  bl #0x9c18                        -> 0x09c18 (outside function list)
  09b4e:  bl #0x9c64                        -> 0x09c64 (outside function list)
  09b52:  bl #0x9b5c                        -> 0x09b5c (outside function list)
  09b56:  bl #0x9db4                        -> 0x09db4 (outside function list)
  09b5a:  pop {pc}                          
```

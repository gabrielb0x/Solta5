# func_0x0e3e4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000e3e4) | `0x0000e3e4` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x0ec70` (bl @0x0000ec92)
- `func_0x0ec70` (bl @0x0000ecf0)


## Disassembly

```asm
  0e3e4:  movs r1, #0                       
  0e3e6:  strh r1, [r0]                     
  0e3e8:  bx lr                             
```

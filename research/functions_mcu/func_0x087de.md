# func_0x087de

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800087de) | `0x000087de` |
| code size | 4 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x083e4` (bl @0x0000841a)
- `func_0x08434` (bl @0x0000845c)
- `func_0x084fc` (bl @0x00008510)
- `func_0x10788` (bl @0x00010794)


## Disassembly

```asm
  087de:  str r1, [r0, #0x18]               
  087e0:  bx lr                             
```

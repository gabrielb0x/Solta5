# func_0x07fd4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080007fd4) | `0x00007fd4` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x0a8c4` (bl @0x0000a8e8)
- `func_0x0a910` (bl @0x0000a938)


## Disassembly

```asm
  07fd4:  mov r1, r0                        
  07fd6:  ldrb r0, [r1]                     
  07fd8:  bx lr                             
```

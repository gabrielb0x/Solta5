# func_0x0833c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000833c) | `0x0000833c` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000c8d — RAM (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x082f0` (bl @0x000082f4)
- `func_0x08348` (bl @0x0000834a)
- `func_0x08380` (bl @0x0000838e)
- `func_0x08468` (bl @0x0000846a)
- `func_0x084a0` (bl @0x000084aa)
- `func_0x0851c` (bl @0x0000852a)


## Disassembly

```asm
  0833c:  ldr r0, [pc, #4]                  -> RAM
  0833e:  ldrb r0, [r0]                     
  08340:  bx lr                             
  ; --- literal pool @0x08344 (1 words) - OUTSIDE function bounds ---
  08344:  .word 0x20000c8d  ; RAM
```

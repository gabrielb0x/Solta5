# func_0x0c894

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c894) | `0x0000c894` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c894:  ldr r0, [pc, #8]                  -> peripheral
  0c896:  ldr r0, [r0, #4]                  
  0c898:  and r0, r0, #0xc                  
  0c89c:  bx lr                             
  ; --- literal pool @0x0c8a0 (1 words) - OUTSIDE function bounds ---
  0c8a0:  .word 0x40021000  ; peripheral
```

# func_0x1d874

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001d874) | `0x0001d874` |
| code size | 26 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x0000bb80 - data @0x0bb80 (r0)
- 0x20000102 — RAM (r4)

## Calls (callees)

- 0x19994 (bl, outside function list)
- 0x1d884 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x1d078` (bl @0x0001d082)


## Disassembly

```asm
  1d874:  push {r4, lr}                     
  1d876:  ldr r4, [pc, #0x18]               -> RAM
  1d878:  cmp r1, #0                        
  1d87a:  beq #0x1d88a                      
  1d87c:  mov r1, r0                        
  1d87e:  ldr r0, [pc, #0x14]               -> data @0x0bb80
  1d880:  bl #0x19994                       -> 0x19994 (outside function list)
  1d884:  strh r0, [r4, #2]                 
  1d886:  sxth r0, r0                       
  1d888:  pop {r4, pc}                      
  1d88a:  movs r0, #0                       
  1d88c:  b #0x1d884                        -> 0x1d884 (outside function list)
  ; --- literal pool @0x1d890 (2 words) - OUTSIDE function bounds ---
  1d890:  .word 0x20000102  ; RAM
  1d894:  .word 0x0000bb80  ; data @0x0bb80
```

# func_0x0cc68

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000cc68) | `0x0000cc68` |
| code size | 76 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40002840 - peripheral (r5)

## Calls (callees)

- 0x0cca0 (b, outside function list)
- 0x0ccb6 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x03168` (bl @0x0000316e)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x0cc86..0x0cc96` (16 B); targets from: 0x0cc78, 0x0cc7e
- `0x0cc96..0x0cca0` (10 B); targets from: 0x0cc84
- `0x0cca0..0x0ccb4` (20 B); targets from: 0x0cc90, 0x0cc94

## Disassembly

```asm
  0cc68:  push {r4, r5, lr}                 
  0cc6a:  mov r1, r0                        
  0cc6c:  movs r0, #0                       
  0cc6e:  movs r2, #0                       
  0cc70:  movs r3, #0                       
  0cc72:  movs r4, #0                       
  0cc74:  cmp.w r1, #0x20000                
  0cc78:  beq #0xcc86                       
  0cc7a:  cmp.w r1, #0x40000                
  0cc7e:  beq #0xcc86                       
  0cc80:  cmp.w r1, #0x80000                
  0cc84:  bne #0xcc96                       
  0cc86:  ldr r5, [pc, #0x30]               -> peripheral
  0cc88:  ldr r5, [r5]                      
  0cc8a:  ubfx r4, r5, #0x10, #8            
  0cc8e:  cmp r4, #0                        
  0cc90:  ble #0xcca0                       
  0cc92:  movs r3, #1                       
  0cc94:  b #0xcca0                         -> 0x0cca0 (outside function list)
  0cc96:  ldr r5, [pc, #0x20]               -> peripheral
  0cc98:  subs r5, #0x38                    
  0cc9a:  ldr r5, [r5]                      
  0cc9c:  and.w r3, r5, r1                  
  0cca0:  ldr r5, [pc, #0x14]               -> peripheral
  0cca2:  subs r5, #0x34                    
  0cca4:  ldr r5, [r5]                      
  0cca6:  and.w r2, r5, r1, lsr #4          
  0ccaa:  cbz r3, #0xccb4                   
  0ccac:  uxth r5, r2                       
  0ccae:  cbz r5, #0xccb4                   
  0ccb0:  movs r0, #1                       
  0ccb2:  b #0xccb6                         -> 0x0ccb6 (outside function list)
  ; --- literal pool @0x0ccb8 (1 words) - OUTSIDE function bounds ---
  0ccb8:  .word 0x40002840  ; peripheral
```

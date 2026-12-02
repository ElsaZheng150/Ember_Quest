import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import '../ember_quest.dart';

class PowerUp extends SpriteComponent with HasGameReference<EmberQuestGame> {
  final Vector2 gridPosition;
  double xOffset;

  final Vector2 velocity = Vector2.zero();

  PowerUp({
    required this.gridPosition,
    required this.xOffset,
  }) : super(size: Vector2.all(64), anchor: Anchor.center); //end of constructor

  @override
  void onLoad() {
    sprite = Sprite(game.images.fromCache('star.png'));
    //Tint the star purple so it looks different.
    setColor(const Color(0xFFB36BFF));
    position = Vector2(
      (gridPosition.x * size.x) + xOffset + (size.x / 2),
      game.size.y - (gridPosition.y * size.y) - (size.y / 2),
    );
    add(RectangleHitbox(collisionType: CollisionType.passive));
    //Make the power up pulse so it stands out.
    add(
      SizeEffect.by(
        Vector2(-16, -16),
        EffectController(
          duration: .5,
          reverseDuration: .5,
          infinite: true,
          curve: Curves.easeInOut,
        ),
      ),
    );
  }//end of onLoad

  @override
  void update(double dt) {
    //Scroll along with the rest of the world.
    velocity.x = game.objectSpeed;
    position += velocity * dt;
    super.update(dt);

    if (position.x < -size.x || game.health <= 0) {
      removeFromParent();
    }//end of if
  }//end of update
}//end of PowerUp
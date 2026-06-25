from django.db import migrations, models

import chat.models


class Migration(migrations.Migration):

    dependencies = [
        ('chat', '0001_initial'),
    ]

    operations = [
        migrations.AddField(
            model_name='message',
            name='file',
            field=models.FileField(blank=True, null=True, upload_to=chat.models.message_upload_path),
        ),
        migrations.AddField(
            model_name='message',
            name='file_name',
            field=models.CharField(blank=True, default='', max_length=255),
        ),
        migrations.AlterField(
            model_name='message',
            name='content',
            field=models.TextField(blank=True, default=''),
        ),
        migrations.AlterField(
            model_name='message',
            name='type',
            field=models.CharField(
                choices=[('TEXT', 'Text'), ('IMAGE', 'Image'), ('FILE', 'File')],
                default='TEXT',
                max_length=20,
            ),
        ),
    ]
